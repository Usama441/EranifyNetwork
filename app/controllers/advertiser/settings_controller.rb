class Advertiser::SettingsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_advertiser!
  before_action :set_user_and_preference
  layout 'advertiser_dashboard'

  def show
  end

  def update
    if @user.update(user_params)
      redirect_to advertiser_settings_path, notice: 'Profile updated successfully!'
    else
      flash.now[:alert] = 'Failed to update profile. Please check the errors.'
      render :show, status: :unprocessable_entity
    end
  end

  def update_preferences
    @preference = current_user.preference || current_user.build_preference
    
    if @preference.update(preference_params)
      redirect_to advertiser_settings_path, notice: 'Preferences updated successfully!'
    else
      redirect_to advertiser_settings_path, alert: 'Failed to update preferences.'
    end
  end

  def change_password
    unless current_user.valid_password?(params[:current_password])
      redirect_to advertiser_settings_path, alert: 'Current password is incorrect.'
      return
    end

    if params[:new_password] != params[:confirm_password]
      redirect_to advertiser_settings_path, alert: 'New passwords do not match.'
      return
    end

    if current_user.update(password: params[:new_password])
      redirect_to advertiser_settings_path, notice: 'Password changed successfully!'
    else
      redirect_to advertiser_settings_path, alert: 'Failed to change password.'
    end
  end

  def deactivate_account
    current_user.update(active: false)
    sign_out current_user
    redirect_to root_path, notice: 'Your account has been deactivated.'
  end

  def delete_account
    if params[:confirmation] == 'DELETE'
      current_user.destroy
      sign_out current_user
      redirect_to root_path, notice: 'Your account has been permanently deleted.'
    else
      redirect_to advertiser_settings_path, alert: 'Please type DELETE to confirm.'
    end
  end

  private

  def set_user_and_preference
    @user = current_user
    @preference = current_user.preference || current_user.build_preference
  end

  def user_params
    params.require(:user).permit(:first_name, :last_name, :email, :phone, :avatar)
  end

  def preference_params
    params.require(:user_preference).permit(
      :email_notifications,
      :campaign_alerts,
      :budget_alerts,
      :task_completions,
      :weekly_reports,
      :marketing_emails,
      :two_factor_enabled,
      :language,
      :timezone,
      :currency,
      :date_format,
      :dark_mode,
      :compact_view,
      :auto_recharge,
      :auto_recharge_threshold,
      :auto_recharge_amount,
      :target_cities,
      :target_all_pakistan
    )
  end

  def ensure_advertiser!
    unless current_user.advertiser? || current_user.admin?
      redirect_to root_path, alert: 'Access denied.'
    end
  end
end