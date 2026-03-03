module Verification
  class AutoVerificationService
    attr_reader :errors

    def initialize(task_completion)
      @task_completion = task_completion
      @task = task_completion.task
      @user = task_completion.user
      @errors = []
    end

    # Main entry point - call this to auto-verify a task completion
    def call
      return false unless @task_completion.pending?
      return false unless @task&.auto_verifiable?

      case @task.verification_type
      when 'auto_video'
        verify_video_task
      when 'android_install'
        verify_android_install
      when 'website_click'
        verify_website_click
      when 'auto_instagram_follow'
        verify_instagram_follow
      else
        @errors << "Unknown verification type"
        false
      end
    end

    private

    # Video verification
    def verify_video_task
      session = @task_completion.video_session

      unless session
        @errors << "No video session found"
        return false
      end

      unless session.fully_watched?
        @errors << "Video was not watched completely"
        return false
      end

      auto_approve!
    end

    # Android install verification
    def verify_android_install
      install_event = @task_completion.install_event

      unless install_event
        @errors << "No install event found"
        return false
      end

      unless install_event.verified?
        @errors << "Install not verified"
        return false
      end

      auto_approve!
    end

    # Website click verification
    def verify_website_click
      token = @task_completion.verification_token

      unless token
        @errors << "No verification token found"
        return false
      end

      unless token.verified?
        @errors << "Token not verified"
        return false
      end

      auto_approve!
    end

    # Instagram follow verification
    def verify_instagram_follow
      verification = @task_completion.instagram_verification

      unless verification
        @errors << "No Instagram verification found"
        return false
      end

      unless verification.verified?
        @errors << "Instagram verification not verified"
        return false
      end

      # If high confidence, auto-approve
      if verification.auto_approval_eligible? && verification.confidence_score >= 0.85
        auto_approve!
      else
        @errors << "Instagram follow verification pending review"
        false
      end
    end

    # Auto-approve and release points
    def auto_approve!
      ActiveRecord::Base.transaction do
        # Update task completion
        @task_completion.update!(
          status: 'approved',
          auto_verified_at: Time.current,
          reviewed_at: Time.current,
          points_awarded: @task.reward_points,
          amount_awarded: points_to_amount(@task.reward_points)
        )

        # Credit user wallet
        credit_wallet!

        # Update user streak
        update_streak!

        # Process referral bonus
        process_referral_bonus!

        # Notify advertiser
        notify_advertiser!

        true
      end
    rescue => e
      @errors << e.message
      false
    end

    def credit_wallet!
      return unless @user.wallet.present?

      @user.wallet.credit!(
        @task_completion.amount_awarded,
        transaction_type: 'earning',
        reference: @task_completion,
        description: "Task completed (auto-verified): #{@task.title}"
      )
    end

    def update_streak!
      @user.streak&.update_streak!
    end

    def process_referral_bonus!
      return unless @user.referrer.present?

      ReferralBonusJob.perform_later(@user.id, @task_completion.points_awarded)
    end

    def notify_advertiser!
      return unless @task.advertiser.present?

      AdvertiserNotificationJob.perform_later(
        advertiser_id: @task.advertiser_id,
        event_type: 'task_completed',
        data: {
          task_id: @task.id,
          task_title: @task.title,
          user_id: @user.id,
          completion_id: @task_completion.id,
          points_awarded: @task_completion.points_awarded,
          verified_at: @task_completion.auto_verified_at,
          verification_method: @task_completion.verification_method
        }
      )
    end

    def points_to_amount(points)
      points * (SystemSetting.points_to_rupee_rate || 0.01)
    end
  end
end