class Earner::SettingsController < Earner::BaseController
  def show
    @user = current_user
  end

  def update
    @user = current_user
    if @user.update(user_params)
      redirect_to earner_settings_path, notice: 'Settings updated successfully!'
    else
      render :show, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:full_name, :phone, :email)
  end
end