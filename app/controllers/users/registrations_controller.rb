# frozen_string_literal: true

class Users::RegistrationsController < Devise::RegistrationsController
  before_action :configure_sign_up_params, only: [:create]

  # POST /resource
  def create
    # Sign out any existing user first
    sign_out :user if user_signed_in?
    
    # Get email from params
    email = params[:user][:email].to_s.strip.downcase
    
    # Check if email already exists - ALWAYS show error, don't send email
    existing_user = User.find_by(email: email)
    if existing_user
      render json: { 
        success: false, 
        errors: ["Email is already registered. Please sign in or use a different email."],
        error_fields: ["email"]
      }, status: :ok
      return
    end
    
    # Validate password presence
    password = params[:user][:password].to_s
    if password.blank?
      render json: {
        success: false,
        errors: ["Password is required"],
        error_fields: ["password"]
      }, status: :ok
      return
    end
    
    # Validate password confirmation
    password_confirmation = params[:user][:password_confirmation].to_s
    if password != password_confirmation
      render json: {
        success: false,
        errors: ["Password confirmation does not match password"],
        error_fields: ["password_confirmation"]
      }, status: :ok
      return
    end
    
    # Validate password length
    if password.length < 6
      render json: {
        success: false,
        errors: ["Password must be at least 6 characters long"],
        error_fields: ["password"]
      }, status: :ok
      return
    end
    
    # Validate first_name
    if params[:user][:first_name].to_s.strip.blank?
      render json: {
        success: false,
        errors: ["First name is required"],
        error_fields: ["first_name"]
      }, status: :ok
      return
    end
    
    # Validate last_name
    if params[:user][:last_name].to_s.strip.blank?
      render json: {
        success: false,
        errors: ["Last name is required"],
        error_fields: ["last_name"]
      }, status: :ok
      return
    end
    
    # Validate phone
    phone = params[:user][:phone].to_s.strip
    if phone.blank?
      render json: {
        success: false,
        errors: ["Phone number is required"],
        error_fields: ["phone"]
      }, status: :ok
      return
    end
    
    # Validate email format
    unless email.match?(/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/)
      render json: {
        success: false,
        errors: ["Please enter a valid email address"],
        error_fields: ["email"]
      }, status: :ok
      return
    end
    
    build_resource(sign_up_params)
    
    # Set additional fields
    resource.role = params[:user][:role] || 'earner'
    
    # Try to save the resource
    if resource.save
      # Generate and send verification code
      code = rand(100000..999999).to_s
      resource.update!(
        verification_code: code,
        code_sent_at: Time.current
      )
      
      # Send verification email
      VerificationMailer.send_verification_code(resource, code).deliver_now
      
      # Store user_id in session for verification
      session['verify_user_id'] = resource.id
      
      # Show verification page
      render json: { 
        success: true, 
        message: "Verification code sent to #{resource.email}",
        user_id: resource.id,
        email: resource.email
      }, status: :ok
    else
      errors = []
      error_fields = []
      
      resource.errors.each do |attribute, message|
        full_msg = resource.errors.full_message(attribute, message)
        errors << full_msg
        error_fields << attribute.to_s
      end
      
      render json: { 
        success: false, 
        errors: errors,
        error_fields: error_fields
      }, status: :ok
    end
  end

  protected

  # If you have extra params to permit, append them to the sanitizer.
  def configure_sign_up_params
    devise_parameter_sanitizer.permit(:sign_up, keys: [:first_name, :last_name, :phone, :role])
  end

  # If you have extra params to permit, append them to the sanitizer.
  def sign_up_params
    params.require(:user).permit(:email, :password, :password_confirmation, :first_name, :last_name, :phone, :role)
  end
end
