class Users::OmniauthController < ApplicationController
  def callback
    auth = request.env['omniauth.auth']
    
    if current_user
      # Connect social account to existing user
      connect_social_account(auth)
    else
      # Sign in or sign up via social
      sign_in_via_social(auth)
    end
  end

  def failure
    redirect_to root_path, alert: "Authentication failed: #{params[:message]}"
  end

  private

  def connect_social_account(auth)
    existing = SocialAccount.find_by(provider: auth.provider, uid: auth.uid)
    
    if existing
      if existing.user == current_user
        redirect_to earner_settings_path, notice: 'Account already connected.'
      else
        redirect_to earner_settings_path, alert: 'This social account is already connected to another user.'
      end
    else
      SocialAccount.from_omniauth(auth, current_user)
      redirect_to earner_settings_path, notice: "#{auth.provider.titleize} account connected successfully!"
    end
  end

  def sign_in_via_social(auth)
    social_account = SocialAccount.find_by(provider: auth.provider, uid: auth.uid)
    
    if social_account
      sign_in(social_account.user)
      redirect_to earner_dashboard_path, notice: "Signed in via #{auth.provider.titleize}!"
    else
      # Create new user
      user = User.new(
        email: auth.info.email,
        first_name: auth.info.first_name || auth.info.name&.split&.first,
        last_name: auth.info.last_name || auth.info.name&.split&.last,
        phone: '0000000000', # Placeholder, user must update
        password: Devise.friendly_token[0, 20]
      )
      
      if user.save
        SocialAccount.from_omniauth(auth, user)
        sign_in(user)
        redirect_to earner_dashboard_path, notice: "Account created via #{auth.provider.titleize}!"
      else
        redirect_to new_user_registration_path, alert: "Could not create account: #{user.errors.full_messages.join(', ')}"
      end
    end
  end
end