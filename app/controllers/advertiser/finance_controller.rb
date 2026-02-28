# frozen_string_literal: true

class Advertiser::FinanceController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_advertiser!
  layout 'advertiser_dashboard'

  def budget
    @finance = Advertiser::FinanceDataService.new(current_user).budget_page_data
  end

  def deposit
    @deposit = Advertiser::FinanceDataService.new(current_user).deposit_page_data
  end

  def process_deposit
    result = Advertiser::DepositService.new(current_user).process(
      params[:amount].to_i,
      params[:payment_method]
    )

    if result[:success]
      redirect_to advertiser_budget_path, notice: "Successfully deposited #{result[:amount]} points!"
    else
      redirect_to advertiser_deposit_path, alert: result[:error]
    end
  end

  def invoices
    @invoices = Advertiser::FinanceDataService.new(current_user).invoices_data
  end

  private

  def ensure_advertiser!
    unless current_user.advertiser? || current_user.admin?
      redirect_to root_path, alert: 'Access denied.'
    end
  end
end