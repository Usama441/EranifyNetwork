module Verification
  class VideoVerificationService
    MAX_SEEKS = 3

    attr_reader :errors

    def initialize(user, task, params = {})
      @user = user
      @task = task
      @params = params
      @errors = []
    end

    # Start watching video - creates a new session
    def start_session
      return invalid_task_error unless @task.auto_video?
      return already_completed_error if already_completed?
      return invalid_video_error unless @task.valid_video_task?
      return multiple_sessions_error if active_session_exists?

      session = VideoWatchSession.get_or_create(@user, @task, {
        ip_address: @params[:ip_address],
        device_fingerprint: @params[:device_fingerprint]
      })

      # Build response with all needed data
      # Use fallback values for missing data
      video_duration = @task.video_duration || 60  # Default to 60 seconds
      required_seconds = @task.required_watch_seconds || video_duration

      response = {
        success: true,
        session_token: session.session_token,
        resumed: session.resumed_at.present?,
        video_type: @task.video_type || "shorts",
        heartbeat_interval: @task.heartbeat_interval_ms,
        required_seconds: required_seconds,
        video_duration: video_duration,
        min_watch_percentage: @task.min_watch_percentage || 100,
        video_id: @task.effective_video_id  # Use effective_video_id for fallback
      }

      # Add checkpoint info for long videos
      if @task.supports_checkpoints? && session.can_resume?
        response[:checkpoint] = session.restore_from_checkpoint
        response[:checkpoint_display] = session.resume_time_display
      end

      response
    rescue ActiveRecord::RecordInvalid => e
      @errors << e.message
      { success: false, errors: @errors }
    end

    # Complete video watching - marks session complete and creates task completion
    def complete_session(session_token, watch_duration:)
      @session = VideoWatchSession.find_by(
        session_token: session_token,
        user: @user,
        task: @task
      )

      return invalid_session_error unless @session
      return session_expired_error if @session.session_expired?
      return seek_violation_error if @session.seek_violation?

      # Validate and clamp duration
      return invalid_watch_duration_negative if watch_duration.negative?

      actual_duration = clamp_duration(watch_duration)

      # Debug logging
      Rails.logger.info("Video verification - Task: #{@task.id}, required: #{@task.required_watch_seconds}, actual: #{actual_duration}")

      # For shorts or videos without required_watch_seconds, accept the video duration
      if @task.required_watch_seconds.nil? || @task.required_watch_seconds <= 0
        # If required_watch_seconds not set, use the video duration
        required = @task.video_duration || actual_duration
      else
        required = @task.required_watch_seconds
      end

      # Allow completion if watched at least 90% of required (for slight timing differences)
      unless actual_duration >= (required * 0.9).floor
        return invalid_watch_duration_with_details(required, actual_duration)
      end

      # Check if already completed (prevent duplicates)
      existing = TaskCompletion.find_by(user: @user, task: @task)
      if existing
        Rails.logger.info("Video verification - Task already completed: TaskCompletion##{existing.id}")
        return {
          success: true,
          points_awarded: existing.points_awarded,
          task_title: @task.title,
          new_balance: @user.wallet&.balance || 0,
          already_completed: true
        }
      end

      ActiveRecord::Base.transaction do
        # Complete the session
        @session.complete_session!(actual_duration: actual_duration)

        # Ensure user has a wallet
        wallet = ensure_user_wallet!

        # Calculate points to award
        points_to_award = @task.reward_points || 0

        # Create task completion with approved status (auto-verified)
        task_completion = TaskCompletion.create!(
          user: @user,
          task: @task,
          status: "approved",
          completed_at: Time.current,
          ip_address: @params[:ip_address],
          video_session_id: @session.id,
          verification_method: "auto_video",
          points_awarded: points_to_award,
          amount_awarded: points_to_amount(points_to_award)
        )

        # Credit points to user wallet
        credit_points_to_wallet(wallet, points_to_award, task_completion)

        # Create notification for the user
        begin
          Notification.create_task_approved_notification(@user, @task.title, points_to_award)
        rescue => e
          Rails.logger.warn("Failed to create notification: #{e.message}")
        end

        # Get updated wallet balance
        wallet.reload

        Rails.logger.info("Video verification SUCCESS - TaskCompletion##{task_completion.id}, Points: #{points_to_award}")

        {
          success: true,
          points_awarded: task_completion.points_awarded,
          task_title: @task.title,
          new_balance: wallet.balance
        }
      end
    rescue ActiveRecord::RecordInvalid => e
      Rails.logger.error("Video validation error: #{e.message}")
      Rails.logger.error("Record errors: #{e.record.errors.full_messages.join(', ')}") if e.record.respond_to?(:errors)
      @errors << e.message
      { success: false, errors: @errors }
    rescue => e
      Rails.logger.error("Video verification error: #{e.class} - #{e.message}")
      Rails.logger.error(e.backtrace.first(10).join("\n"))
      @errors << e.message
      { success: false, errors: @errors }
    end

    # Heartbeat to track active watching (dynamic interval based on video type)
    def heartbeat(session_token)
      @session = VideoWatchSession.find_by(
        session_token: session_token,
        user: @user
      )

      return { success: false } unless @session
      return { success: false, error: "Session expired" } if @session.session_expired?

      # Get increment from params (defaults to 1 second per heartbeat)
      increment = @params[:increment] || 1

      # Calculate current duration
      current_duration = @session.watch_duration.to_i + increment

      # Bounds check - don't exceed video duration
      current_duration = [ current_duration, @task.video_duration ].min

      # Update session
      @session.update!(watch_duration: current_duration)
      @session.calculate_watch_percentage!

      # Calculate remaining
      remaining = [ @task.required_watch_seconds - current_duration, 0 ].max

      # Check if completed via heartbeat
      completed = current_duration >= @task.required_watch_seconds

      {
        success: true,
        watch_percentage: @session.watch_percentage,
        watch_duration: @session.watch_duration,
        required_watch_seconds: @task.required_watch_seconds,
        remaining_seconds: remaining,
        completed: completed,
        heartbeat_interval: @task.heartbeat_interval_ms
      }
    end

    # Report seek event (fraud prevention)
    def report_seek(session_token)
      @session = VideoWatchSession.find_by(
        session_token: session_token,
        user: @user
      )

      return { success: false, error: "Session not found" } unless @session

      @session.flag_seek!

      if @session.seek_violation?
        @session.abandon_session!
        { success: false, error: "Too many seeks detected", violation: true }
      else
        {
          success: true,
          seeks_remaining: @session.remaining_seeks,
          warning: "Seeking detected (#{@session.seek_count}/#{MAX_SEEKS} allowed)"
        }
      end
    end

    # Save checkpoint for long videos
    def save_checkpoint(session_token, current_time, progress_data)
      @session = VideoWatchSession.find_by(
        session_token: session_token,
        user: @user
      )

      return { success: false, error: "Session not found" } unless @session
      return { success: false, error: "Checkpoints not supported" } unless @task.supports_checkpoints?

      if @session.save_checkpoint!(current_time, progress_data)
        {
          success: true,
          checkpoint_saved_at: @session.last_checkpoint_at,
          checkpoint_count: @session.checkpoint_count,
          max_checkpoints: @task.max_checkpoints
        }
      else
        { success: false, error: "Could not save checkpoint" }
      end
    end

    # Abandon session (if user closes window)
    def abandon_session(session_token)
      @session = VideoWatchSession.find_by(
        session_token: session_token,
        user: @user
      )

      return { success: false, error: "Session not found" } unless @session

      @session.abandon_session!

      { success: true, message: "Session abandoned" }
    end

    private

    def already_completed?
      TaskCompletion.exists?(user: @user, task: @task)
    end

    def active_session_exists?
      VideoWatchSession.active_session_for?(@user, @task)
    end

    def valid_watch_duration?(duration)
      duration >= @task.required_watch_seconds
    end

    def clamp_duration(duration)
      [ [ duration, 0 ].max, @task.video_duration ].min
    end

    # Ensure user has a wallet (create if needed)
    def ensure_user_wallet!
      @user.wallet || @user.create_wallet!
    end

    # Convert points to monetary amount using system rate
    def points_to_amount(points)
      return 0 if points.nil? || points.zero?

      # Get conversion rate from system settings
      rate = SystemSetting.points_to_rupee_rate rescue 0.01
      (points * rate).to_f
    end

    # Credit points to wallet directly
    def credit_points_to_wallet(wallet, points, task_completion)
      return if points.nil? || points.zero?

      wallet.credit!(
        points,
        transaction_type: "earning",
        reference: task_completion,
        description: "Earned from video task: #{@task.title}"
      )
    end

    # ============================================================
    # ERROR METHODS
    # ============================================================

    def invalid_task_error
      @errors << "Invalid task type for video verification"
      { success: false, errors: @errors }
    end

    def already_completed_error
      @errors << "Task already completed"
      { success: false, errors: @errors }
    end

    def invalid_video_error
      @errors << "Video task is not properly configured"
      { success: false, errors: @errors }
    end

    def invalid_session_error
      @errors << "Invalid or expired session"
      { success: false, errors: @errors }
    end

    def session_expired_error
      @errors << "Session has expired"
      { success: false, errors: @errors }
    end

    def invalid_watch_duration
      @errors << "Video was not watched completely (required: #{@task.required_watch_seconds}s, watched: #{clamp_duration(@params[:watch_duration] || 0)}s)"
      { success: false, errors: @errors }
    end

    def invalid_watch_duration_with_details(required, actual)
      @errors << "Video was not watched completely (required: #{required}s, watched: #{actual}s)"
      { success: false, errors: @errors }
    end

    def invalid_watch_duration_negative
      @errors << "Invalid watch duration"
      { success: false, errors: @errors }
    end

    def multiple_sessions_error
      @errors << "You already have an active session for this task"
      { success: false, errors: @errors }
    end

    def seek_violation_error
      @errors << "Too many seeks detected - task failed"
      { success: false, errors: @errors }
    end
  end
end
