class Referral < ApplicationRecord
  # Include concerns
  include Pointable

  # Associations
  belongs_to :referrer, class_name: 'User'
  belongs_to :referee, class_name: 'User'

  # Enums
  enum :status, { pending: 'pending', active: 'active', inactive: 'inactive' }

  # Validations
  validates :referee_id, uniqueness: true
  validate :cannot_refer_self

  # Scopes
  scope :for_referrer, ->(user) { where(referrer: user) }
  scope :paid_bonus, -> { where('bonus_awarded > 0') }

  # Activate referral
  def activate!
    return if active?

    transaction do
      update!(status: 'active', activated_at: Time.current)
      award_fixed_bonus!
    end

    # Clear dashboard cache for referrer
    Earner::DashboardDataService.clear_cache(referrer.id)
  end

  # Award percentage bonus when referee earns
  def award_percentage_bonus(points_earned)
    return unless active?

    percentage = SystemSetting.referral_percentage
    bonus_points = (points_earned * percentage / 100).round
    return if bonus_points <= 0

    bonus_amount = points_to_amount(bonus_points)

    transaction do
      referrer.wallet.add_referral_earnings!(bonus_amount)
      increment!(:percentage_earned, bonus_amount)
    end

    bonus_points
  end

  # Calculate fixed bonus for referrer
  def calculate_fixed_bonus
    referrals_count = Referral.where(referrer: referrer, status: 'active').count - 1
    max_count = SystemSetting.referral_max_count
    max_bonus = SystemSetting.referral_max_bonus

    return 0 if referrals_count >= max_count

    if referrals_count == 0
      SystemSetting.referral_first_bonus
    else
      [SystemSetting.referral_subsequent_bonus, max_bonus - (referrals_count * SystemSetting.referral_subsequent_bonus)].min
    end
  end

  # Display name for referee
  def referee_display_name
    name = referee.full_name
    name[0..1] + '...' + name.split.last[0]
  end

  # Status badge
  def status_badge
    case status
    when 'pending' then { class: 'badge-warning', text: 'Pending' }
    when 'active' then { class: 'badge-success', text: 'Active' }
    when 'inactive' then { class: 'badge-secondary', text: 'Inactive' }
    end
  end

  private

  def award_fixed_bonus!
    bonus_points = calculate_fixed_bonus
    return if bonus_points <= 0

    bonus_amount = points_to_amount(bonus_points)

    referrer.wallet.add_referral_earnings!(bonus_amount)
    update!(bonus_awarded: bonus_points)
  end

  def cannot_refer_self
    errors.add(:referee, "can't be yourself") if referrer == referee
  end
end
