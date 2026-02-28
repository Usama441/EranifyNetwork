# frozen_string_literal: true

class Advertiser::DashboardController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_advertiser!

  layout 'advertiser_dashboard'

  def index
    @dashboard = Advertiser::DashboardDataService.new(current_user).call
    @user = current_user
  end

  private

  def ensure_advertiser!
    return if current_user.advertiser? || current_user.admin?

    redirect_to root_path, alert: 'Access denied.'
  end
end