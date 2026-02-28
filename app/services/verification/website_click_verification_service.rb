module Verification
  class WebsiteClickVerificationService
    attr_reader :errors

    def initialize(user, task, params = {})
      @user = user
      @task = task
      @params = params
      @errors = []
    end

    # Generate a unique tracking link for the user
    def generate_tracking_link
      return invalid_task_error unless @task.website_click?
      return invalid_website_error unless @task.valid_website_task?
      return already_completed_error if already_completed?

      # Check if token already exists for this user/task
      existing_token = TaskVerificationToken.find_by(user: @user, task: @task)
      
      if existing_token&.valid_for_verification?
        return { 
          success: true, 
          tracking_url: existing_token.tracking_url,
          expires_at: existing_token.expires_at
        }
      end

      # Create new token
      token = TaskVerificationToken.create!(
        user: @user,
        task: @task,
        expires_at: @task.token_expiry_hours.hours.from_now,
        status: 'pending'
      )

      { 
        success: true, 
        tracking_url: token.tracking_url,
        expires_at: token.expires_at
      }
    rescue => e
      @errors << e.message
      { success: false, errors: @errors }
    end

    # Process click from tracking link (public endpoint)
    def process_click(token_string, ip_address:, user_agent: nil, device_fingerprint: nil)
      @token = TaskVerificationToken.find_by(token: token_string)

      return invalid_token_error unless @token
      return expired_token_error if @token.expired?
      return already_verified_error if @token.verified?

      # Fraud prevention: Check for duplicate IP
      if ip_already_used?(ip_address)
        return duplicate_ip_error
      end

      # Fraud prevention: Check for device fingerprint duplicate
      if device_fingerprint && device_already_used?(device_fingerprint)
        return duplicate_device_error
      end

      ActiveRecord::Base.transaction do
        # Mark token as clicked
        @token.mark_clicked!(
          ip_address: ip_address,
          user_agent: user_agent,
          device_fingerprint: device_fingerprint
        )

        # Auto-verify if immediate verification is configured
        if immediate_verification?
          auto_verify_click
        end

        { 
          success: true, 
          redirect_url: @task.target_url,
          verified: immediate_verification?
        }
      end
    rescue => e
      @errors << e.message
      { success: false, errors: @errors }
    end

    # Complete verification manually (if not immediate)
    def complete_verification(token_string)
      @token = TaskVerificationToken.find_by(token: token_string)

      return invalid_token_error unless @token
      return not_clicked_error unless @token.clicked?
      return already_verified_error if @token.verified?
      return expired_token_error if @token.expired?

      auto_verify_click
    end

    private

    def already_completed?
      TaskCompletion.exists?(user: @user, task: @task)
    end

    def immediate_verification?
      # Check task metadata for verification config
      # Default to immediate verification for website clicks
      @task.metadata&.dig('immediate_verification') != false
    end

    def auto_verify_click
      # Mark token as verified
      @token.mark_verified!

      # Create task completion
      task_completion = TaskCompletion.create!(
        user: @token.user,
        task: @task,
        status: 'pending',
        completed_at: Time.current,
        ip_address: @token.ip_address,
        verification_token_id: @token.id,
        verification_method: 'website_click',
        verification_data: {
          clicked_at: @token.clicked_at,
          ip_address: @token.ip_address,
          user_agent: @token.user_agent,
          device_fingerprint: @token.device_fingerprint
        }
      )

      # Auto-verify using the main service
      Verification::AutoVerificationService.new(task_completion).call

      { success: true, verified: true }
    end

    def ip_already_used?(ip_address)
      return false unless ip_address.present?

      TaskVerificationToken.joins(:task)
        .where(task: { id: @task.id })
        .where(ip_address: ip_address)
        .where.not(user: @token&.user || @user)
        .exists?
    end

    def device_already_used?(device_fingerprint)
      return false unless device_fingerprint.present?

      TaskVerificationToken.joins(:task)
        .where(task: { id: @task.id })
        .where(device_fingerprint: device_fingerprint)
        .where.not(user: @token&.user || @user)
        .exists?
    end

    def invalid_task_error
      @errors << "Invalid task type for website verification"
      { success: false, errors: @errors }
    end

    def invalid_website_error
      @errors << "Website task is not properly configured"
      { success: false, errors: @errors }
    end

    def already_completed_error
      @errors << "Task already completed"
      { success: false, errors: @errors }
    end

    def invalid_token_error
      @errors << "Invalid tracking link"
      { success: false, errors: @errors }
    end

    def expired_token_error
      @errors << "Tracking link has expired"
      { success: false, errors: @errors }
    end

    def already_verified_error
      @errors << "This link has already been used"
      { success: false, errors: @errors }
    end

    def not_clicked_error
      @errors << "Link has not been clicked yet"
      { success: false, errors: @errors }
    end

    def duplicate_ip_error
      @errors << "This IP address has already been used for this task"
      { success: false, errors: @errors }
    end

    def duplicate_device_error
      @errors << "This device has already been used for this task"
      { success: false, errors: @errors }
    end
  end
end