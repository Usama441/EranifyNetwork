class Advertiser::DashboardController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_advertiser!

  def index
    @user = current_user
  end

  private

  def ensure_advertiser!
    unless current_user.advertiser? || current_user.admin?
      redirect_to root_path, alert: 'Access denied.'
    end
  end
end
