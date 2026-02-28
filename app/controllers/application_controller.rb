class ApplicationController < ActionController::Base
  # Include Pundit for authorization
  include Pundit::Authorization
  
  # Handle Pundit authorization errors
  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized
  
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern
  
  # Devise helpers
  before_action :configure_permitted_parameters, if: :devise_controller?
  
  protected
  
  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:first_name, :last_name, :phone, :role])
    devise_parameter_sanitizer.permit(:sign_in, keys: [:email, :password])
  end
  
  private
  
  # Handle Pundit authorization errors
  def user_not_authorized(exception)
    policy_name = exception.policy.class.to_s.underscore
    
    flash[:alert] = t "#{policy_name}.#{exception.query}", scope: "pundit", default: "You are not authorized to perform this action."
    redirect_to(request.referrer || root_path)
  end
end