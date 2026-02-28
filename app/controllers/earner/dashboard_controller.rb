# frozen_string_literal: true

class Earner::DashboardController < Earner::BaseController
  def index
    @dashboard = Earner::DashboardDataService.new(current_user).call
  end
end