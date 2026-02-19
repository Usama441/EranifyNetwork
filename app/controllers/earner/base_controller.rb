class Earner::BaseController < ApplicationController
  layout 'earner_dashboard'
  
  before_action :authenticate_user!
  before_action :ensure_earner!

  private

  def ensure_earner!
    unless current_user.earner? || current_user.admin?
      redirect_to root_path, alert: 'Access denied. This area is for earners only.'
    end
  end
end