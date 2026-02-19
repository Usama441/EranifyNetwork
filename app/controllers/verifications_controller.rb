class VerificationsController < ApplicationController
  # No authentication needed - we use user_id from registration

  def show
    # Show verification page - requires user in session
    user_id = session['verify_user_id']
    @user = User.find_by(id: user_id)
    
    unless @user
      redirect_to new_user_session_path, alert: "Please register first."
      return
    end
    
    if @user.verified_at.present?
      # Already verified - redirect to dashboard
      sign_in(@user)
      redirect_to after_verification_path
    end
  end

  def create
    # Get user from session or params
    user_id = session['verify_user_id'] || params[:user_id]
    @user = User.find_by(id: user_id)
    
    unless @user
      render json: { success: false, error: "User not found. Please register again." }, status: :not_found
      return
    end
    
    # Generate 6-digit code
    code = rand(100000..999999).to_s
    
    @user.update!(
      verification_code: code,
      code_sent_at: Time.current
    )
    
    # Send verification email
    VerificationMailer.send_verification_code(@user, code).deliver_now
    
    render json: { success: true, message: "Verification code sent to #{@user.email}" }
  end

  def verify
    user_id = session['verify_user_id'] || params[:user_id]
    @user = User.find_by(id: user_id)
    
    unless @user
      render json: { success: false, error: "User not found. Please register again." }, status: :not_found
      return
    end
    
    code = params[:verification_code]
    
    if @user.verified_at.present?
      sign_in(@user)
      redirect_to after_verification_path and return
    end
    
    # Check if code is valid and not expired (15 minutes)
    if @user.verification_code == code
      if @user.code_sent_at.present? && @user.code_sent_at > 15.minutes.ago
        @user.update!(
          verification_code: nil,
          verified_at: Time.current
        )
        
        # Sign in the user after verification
        sign_in(@user)
        
        # Clear the verification session
        session.delete('verify_user_id')
        
        render json: { 
          success: true, 
          message: "Email verified successfully!",
          redirect: after_verification_path
        }
      else
        render json: { success: false, error: "Verification code has expired. Please request a new one." }, status: :unprocessable_entity
      end
    else
      render json: { success: false, error: "Invalid verification code." }, status: :unprocessable_entity
    end
  end

  def resend
    user_id = session['verify_user_id'] || params[:user_id]
    @user = User.find_by(id: user_id)
    
    unless @user
      render json: { success: false, error: "User not found. Please register again." }, status: :not_found
      return
    end
    
    if @user.verified_at.present?
      render json: { success: false, error: "Email already verified." }, status: :unprocessable_entity
      return
    end
    
    # Check cooldown (60 seconds)
    if @user.code_sent_at.present? && @user.code_sent_at > 60.seconds.ago
      remaining = 60 - (Time.current - @user.code_sent_at).to_i
      render json: { success: false, error: "Please wait #{remaining} seconds before requesting a new code." }, status: :unprocessable_entity
      return
    end
    
    # Generate new code
    code = rand(100000..999999).to_s
    
    @user.update!(
      verification_code: code,
      code_sent_at: Time.current
    )
    
    VerificationMailer.send_verification_code(@user, code).deliver_now
    
    render json: { success: true, message: "New verification code sent!" }
  end

  # Allow users to request verification by email if session is lost
  def request_verification
    email = params[:email]
    
    unless email.present?
      render json: { success: false, error: "Please provide your email address." }, status: :bad_request
      return
    end
    
    @user = User.find_by(email: email.downcase.strip)
    
    unless @user
      render json: { success: false, error: "No account found with this email address." }, status: :not_found
      return
    end
    
    if @user.verified_at.present?
      render json: { success: false, error: "This email is already verified. Please sign in." }, status: :unprocessable_entity
      return
    end
    
    # Check cooldown (60 seconds)
    if @user.code_sent_at.present? && @user.code_sent_at > 60.seconds.ago
      remaining = 60 - (Time.current - @user.code_sent_at).to_i
      render json: { success: false, error: "Please wait #{remaining} seconds before requesting a new code." }, status: :unprocessable_entity
      return
    end
    
    # Store user in session
    session['verify_user_id'] = @user.id
    
    # Generate new code
    code = rand(100000..999999).to_s
    
    @user.update!(
      verification_code: code,
      code_sent_at: Time.current
    )
    
    VerificationMailer.send_verification_code(@user, code).deliver_now
    
    render json: { 
      success: true, 
      message: "Verification code sent to #{@user.email}!",
      email: @user.email
    }
  end

  private

  def after_verification_path
    if @user&.role == "advertiser" || @user&.advertiser?
      advertiser_dashboard_path
    else
      earner_dashboard_path
    end
  end
end
