# frozen_string_literal: true

module Pointable
  extend ActiveSupport::Concern

  included do
    def points_to_amount(points)
      rate = SystemSetting.points_to_rupee_rate
      (points.to_f / rate).round(2)
    end

    def amount_to_points(amount)
      rate = SystemSetting.points_to_rupee_rate
      (amount.to_f * rate).round
    end
  end
end
