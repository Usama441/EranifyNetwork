class TrackingController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :verify_authenticity_token

  # GET /t/:token
  # Public endpoint for tracking link clicks
  def click
    token = TaskVerificationToken.find_by(token: params[:token])

    if token.nil?
      redirect_to root_path, alert: "Invalid link"
      return
    end

    if token.expired?
      redirect_to root_path, alert: "This link has expired"
      return
    end

    if token.verified?
      redirect_to token.task.target_url, notice: "Already verified"
      return
    end

    # Process the click
    service = Verification::WebsiteClickVerificationService.new(
      token.user,
      token.task,
      ip_address: request.remote_ip
    )

    result = service.process_click(
      params[:token],
      ip_address: request.remote_ip,
      user_agent: request.user_agent,
      device_fingerprint: params[:df]
    )

    if result[:success]
      # Redirect to target URL
      redirect_to result[:redirect_url], allow_other_host: true
    else
      redirect_to root_path, alert: result[:errors]&.join(', ') || "Verification failed"
    end
  end

  # POST /tracking/android/install
  # Endpoint for Android app to report install
  def android_install
    install_token = params[:install_token]
    referrer_data = params[:referrer]

    token = TaskVerificationToken.find_by(token: install_token)

    if token.nil?
      render json: { success: false, error: "Invalid token" }, status: :not_found
      return
    end

    if token.expired?
      render json: { success: false, error: "Token expired" }, status: :gone
      return
    end

    # Parse referrer data from Play Store
    referrer_params = parse_referrer(referrer_data)

    # Create or update install event
    install_event = AndroidInstallEvent.find_or_initialize_by(
      verification_token: token
    )

    install_event.assign_attributes(
      user: token.user,
      task: token.task,
      package_name: params[:package_name] || token.task.package_name,
      install_time: Time.current,
      referrer_url: referrer_data,
      utm_source: referrer_params[:utm_source],
      utm_medium: referrer_params[:utm_medium],
      utm_campaign: referrer_params[:utm_campaign],
      utm_content: referrer_params[:utm_content],
      utm_term: referrer_params[:utm_term],
      ip_address: request.remote_ip,
      device_fingerprint: params[:device_fingerprint],
      verified: true,
      verified_at: Time.current
    )

    if install_event.save
      # Mark token as verified
      token.update!(
        status: 'verified',
        verified_at: Time.current,
        ip_address: request.remote_ip,
        device_fingerprint: params[:device_fingerprint]
      )

      render json: { success: true, message: "Install recorded" }, status: :ok
    else
      render json: { success: false, errors: install_event.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # GET /tracking/status/:token
  # Check if a token has been verified
  def status
    token = TaskVerificationToken.find_by(token: params[:token])

    if token.nil?
      render json: { success: false, error: "Invalid token" }, status: :not_found
      return
    end

    render json: {
      success: true,
      status: token.status,
      verified: token.verified?,
      expired: token.expired?,
      task: {
        id: token.task.id,
        title: token.task.title,
        points: token.task.reward_points
      }
    }
  end

  private

  def parse_referrer(referrer_string)
    return {} if referrer_string.blank?

    # Parse URL-encoded referrer string
    CGI.parse(referrer_string).transform_values(&:first)
  rescue
    {}
  end
end