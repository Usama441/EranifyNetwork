class Earner::SettingsController < Earner::BaseController
  before_action :set_user
  before_action :set_preference

  # Show settings page
  def show
  end

  # Update profile
  def update_profile
    if @user.update(profile_params)
      redirect_to earner_settings_path, notice: 'Profile updated successfully!'
    else
      render :show, status: :unprocessable_entity
    end
  end

  # Update avatar
  def update_avatar
    if @user.avatar.attach(params[:user][:avatar])
      redirect_to earner_settings_path, notice: 'Avatar updated successfully!'
    else
      redirect_to earner_settings_path, alert: 'Failed to update avatar.'
    end
  end

  # Change password
  def change_password
    unless @user.valid_password?(params[:current_password])
      redirect_to earner_settings_path, alert: 'Current password is incorrect.'
      return
    end

    if @user.update(password: params[:new_password], password_confirmation: params[:new_password_confirmation])
      redirect_to earner_settings_path, notice: 'Password changed successfully!'
    else
      redirect_to earner_settings_path, alert: @user.errors.full_messages.join(', ')
    end
  end

  # Logout all devices
  def logout_all_devices
    @user.user_sessions.where.not(session_id: session.id).delete_all
    redirect_to earner_settings_path, notice: 'All other sessions have been logged out.'
  end

  # Revoke specific session
  def revoke_session
    user_session = @user.user_sessions.find_by(id: params[:session_id])
    if user_session && user_session.session_id != session.id
      user_session.destroy
      redirect_to earner_settings_path, notice: 'Session revoked successfully.'
    else
      redirect_to earner_settings_path, alert: 'Cannot revoke current session.'
    end
  end

  # Update preferences
  def update_preferences
    if @preference.update(preference_params)
      redirect_to earner_settings_path, notice: 'Preferences updated successfully!'
    else
      render :show, status: :unprocessable_entity
    end
  end

  # Connect Google
  def connect_google
    redirect_to '/auth/google_oauth2'
  end

  # Disconnect Google
  def disconnect_google
    google_account = @user.social_accounts.google.first
    if google_account&.destroy
      redirect_to earner_settings_path, notice: 'Google account disconnected.'
    else
      redirect_to earner_settings_path, alert: 'Failed to disconnect Google account.'
    end
  end

  # Deactivate account
  def deactivate_account
    if @user.deactivate!
      sign_out(@user)
      redirect_to root_path, notice: 'Your account has been deactivated.'
    else
      redirect_to earner_settings_path, alert: 'Failed to deactivate account.'
    end
  end

  # Delete account
  def delete_account
    if params[:confirmation] == 'DELETE'
      @user.soft_delete!
      sign_out(@user)
      redirect_to root_path, notice: 'Your account has been deleted.'
    else
      redirect_to earner_settings_path, alert: 'Please type DELETE to confirm.'
    end
  end

  private

  def set_user
    @user = current_user
  end

  def set_preference
    @preference = UserPreference.for_user(current_user)
  end

  def profile_params
    params.require(:user).permit(:first_name, :last_name, :username, :email, :phone, :city, :date_of_birth, :gender, :address, :avatar)
  end

  def preference_params
    params.require(:user_preference).permit(
      :email_notifications, :push_notifications, :marketing_emails,
      :task_reminders, :withdrawal_notifications, :referral_notifications,
      :language, :currency, :theme,
      :profile_visible, :show_activity_status,
      :two_factor_enabled
    )
  end
end