# frozen_string_literal: true

class Users::SessionsController < Devise::SessionsController
  # Override create to check if user is verified and return JSON
  def create
    # Find the user by email
    user = User.find_by(email: params[:user][:email].to_s.strip.downcase)
    
    # Check if user exists
    unless user
      respond_to do |format|
        format.html { redirect_to new_user_session_path, alert: 'Invalid email or password.' }
        format.json { render json: { success: false, error: 'Invalid email or password.' }, status: :ok }
      end
      return
    end
    
    # Check password
    unless user.valid_password?(params[:user][:password])
      respond_to do |format|
        format.html { redirect_to new_user_session_path, alert: 'Invalid email or password.' }
        format.json { render json: { success: false, error: 'Invalid email or password.' }, status: :ok }
      end
      return
    end
    
    # Check if user is verified
    if !user.verified?
      # User exists but is not verified
      # Store user_id in session for verification
      session['verify_user_id'] = user.id
      
      # Generate and send a new verification code
      code = rand(100000..999999).to_s
      user.update!(
        verification_code: code,
        code_sent_at: Time.current
      )
      
      # Send verification email
      VerificationMailer.send_verification_code(user, code).deliver_now
      
      respond_to do |format|
        format.html {
          redirect_to verify_path, notice: 'Your email is not verified. A new verification code has been sent to your email.'
        }
        format.json { 
          render json: { 
            success: false, 
            needs_verification: true,
            message: 'Your email is not verified. A new verification code has been sent to your email.',
            email: user.email
          }, status: :ok
        }
      end
      return
    end
    
    # Sign in the user
    sign_in(user)
    
    # Determine redirect path based on role
    redirect_path = after_sign_in_path_for(user)
    
    respond_to do |format|
      format.html { redirect_to redirect_path }
      format.json { 
        render json: { 
          success: true, 
          message: 'Login successful!',
          redirect: redirect_path
        }, status: :ok
      }
    end
  end
  
  protected
  
  def after_sign_in_path_for(resource)
    if resource.earner?
      earner_dashboard_path
    elsif resource.advertiser?
      advertiser_dashboard_path
    else
      root_path
    end
  end
end
