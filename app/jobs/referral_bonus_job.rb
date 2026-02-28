class ReferralBonusJob < ApplicationJob
  queue_as :default

  def perform(user_id, points_earned)
    user = User.find_by(id: user_id)
    return unless user&.referrer.present?

    referral = Referral.find_by(referee: user)
    return unless referral&.active?

    # Award percentage bonus to referrer
    referral.award_percentage_bonus(points_earned)
  end
end