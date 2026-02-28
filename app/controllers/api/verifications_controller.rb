class Api::VerificationsController < ApplicationController
  skip_before_action :verify_authenticity_token
  before_action :authenticate_user!
  before_action :set_task

  # POST /api/tasks/:task_id/verifications/start
  def start
    result = start_verification

    if result[:success]
      render json: result, status: :ok
    else
      render json: { errors: result[:errors] }, status: :unprocessable_entity
    end
  end

  # POST /api/tasks/:task_id/verifications/complete
  def complete
    result = complete_verification

    if result[:success]
      render json: result, status: :ok
    else
      render json: { errors: result[:errors] }, status: :unprocessable_entity
    end
  end

  # POST /api/tasks/:task_id/verifications/heartbeat
  def heartbeat
    result = process_heartbeat

    if result[:success]
      render json: result, status: :ok
    else
      render json: { errors: result[:errors] }, status: :unprocessable_entity
    end
  end

  # POST /api/tasks/:task_id/verifications/report_seek
  def report_seek
    return render json: { errors: ['Only for video tasks'] }, status: :unprocessable_entity unless @task.auto_video?

    service = Verification::VideoVerificationService.new(
      current_user,
      @task,
      ip_address: request.remote_ip,
      device_fingerprint: params[:device_fingerprint]
    )

    result = service.report_seek(params[:session_token])

    if result[:success]
      render json: result, status: :ok
    else
      render json: result, status: result[:violation] ? :forbidden : :unprocessable_entity
    end
  end

  # POST /api/tasks/:task_id/verifications/checkpoint
  def checkpoint
    return render json: { errors: ['Only for long video tasks'] }, status: :unprocessable_entity unless @task.supports_checkpoints?

    service = Verification::VideoVerificationService.new(
      current_user,
      @task,
      ip_address: request.remote_ip,
      device_fingerprint: params[:device_fingerprint]
    )

    result = service.save_checkpoint(
      params[:session_token],
      params[:current_time],
      {
        percentage: params[:progress_percentage],
        heartbeat_count: params[:heartbeat_count]
      }
    )

    if result[:success]
      render json: result, status: :ok
    else
      render json: result, status: :unprocessable_entity
    end
  end

  # POST /api/tasks/:task_id/verifications/abandon
  def abandon
    service = Verification::VideoVerificationService.new(
      current_user,
      @task,
      ip_address: request.remote_ip,
      device_fingerprint: params[:device_fingerprint]
    )

    result = service.abandon_session(params[:session_token])

    if result[:success]
      render json: result, status: :ok
    else
      render json: result, status: :unprocessable_entity
    end
  end

  # GET /api/tasks/:task_id/verifications/status
  def status
    completion = TaskCompletion.find_by(user: current_user, task: @task)

    render json: {
      completed: completion&.approved?,
      status: completion&.status,
      points_awarded: completion&.points_awarded,
      verification_method: completion&.verification_method
    }
  end

  private

  def set_task
    @task = Task.find(params[:task_id])
  end

  def start_verification
    case @task.verification_type
    when 'auto_video'
      start_video_session
    when 'website_click'
      generate_tracking_link
    when 'android_install'
      generate_install_token
    else
      { success: false, errors: ['Invalid verification type'] }
    end
  end

  def complete_verification
    case @task.verification_type
    when 'auto_video'
      complete_video_session
    when 'website_click'
      verify_website_click
    when 'android_install'
      verify_android_install
    else
      { success: false, errors: ['Invalid verification type'] }
    end
  end

  def process_heartbeat
    return { success: false, errors: ['Only for video tasks'] } unless @task.auto_video?

    service = Verification::VideoVerificationService.new(
      current_user,
      @task,
      ip_address: request.remote_ip,
      device_fingerprint: params[:device_fingerprint]
    )

    service.heartbeat(params[:session_token])
  end

  # Video specific methods
  def start_video_session
    service = Verification::VideoVerificationService.new(
      current_user,
      @task,
      ip_address: request.remote_ip,
      device_fingerprint: params[:device_fingerprint]
    )

    service.start_session
  end

  def complete_video_session
    service = Verification::VideoVerificationService.new(
      current_user,
      @task,
      ip_address: request.remote_ip,
      device_fingerprint: params[:device_fingerprint]
    )

    service.complete_session(
      params[:session_token],
      watch_duration: params[:watch_duration].to_i
    )
  end

  # Website click specific methods
  def generate_tracking_link
    service = Verification::WebsiteClickVerificationService.new(
      current_user,
      @task,
      ip_address: request.remote_ip
    )

    result = service.generate_tracking_link

    if result[:success]
      # Add tracking URL to response
      result[:redirect_url] = @task.target_url
    end

    result
  end

  def verify_website_click
    token = TaskVerificationToken.find_by(
      user: current_user,
      task: @task,
      token: params[:token]
    )

    return { success: false, errors: ['Invalid token'] } unless token

    service = Verification::WebsiteClickVerificationService.new(
      current_user,
      @task,
      ip_address: request.remote_ip
    )

    service.complete_verification(params[:token])
  end

  # Android install specific methods
  def generate_install_token
    token = TaskVerificationToken.find_or_create_by(
      user: current_user,
      task: @task
    ) do |t|
      t.expires_at = 24.hours.from_now
      t.status = 'pending'
    end

    { success: true, install_token: token.token, expires_at: token.expires_at }
  end

  def verify_android_install
    token = TaskVerificationToken.find_by(
      user: current_user,
      task: @task,
      token: params[:install_token]
    )

    return { success: false, errors: ['Invalid install token'] } unless token

    install_event = AndroidInstallEvent.find_by(
      verification_token: token,
      verified: true
    )

    return { success: false, errors: ['Install not verified yet'] } unless install_event

    # Create task completion and verify
    task_completion = TaskCompletion.create!(
      user: current_user,
      task: @task,
      status: 'pending',
      verification_token_id: token.id,
      install_event_id: install_event.id,
      verification_method: 'android_install',
      ip_address: request.remote_ip
    )

    Verification::AutoVerificationService.new(task_completion).call

    { success: true, points_awarded: task_completion.points_awarded }
  end
end