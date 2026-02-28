class Earner::ReferralsController < Earner::BaseController
  def index
    load_referral_info
    load_stats
    load_referrals
    load_bonuses
  end

  private

  def load_referral_info
    @referral_code = current_user.referral_code
    @referral_link = referral_url(@referral_code)
  end

  def referral_url(code)
    host = Rails.application.config.action_mailer.default_url_options[:host] || 'localhost:3000'
    protocol = Rails.application.config.force_ssl ? 'https' : 'http'
    "#{protocol}://#{host}/register?ref=#{code}"
  end

  def load_stats
    referrals = current_user.referrals_made
    
    @stats = {
      total_referrals: referrals.count,
      active_referrals: referrals.active.count,
      total_earned: current_user.referral_earnings.round(2),
      pending_bonus: referrals.pending.sum(:bonus_awarded)
    }
  end

  def load_referrals
    @referrals = current_user.referrals_made
                             .includes(:referee)
                             .order(created_at: :desc)
                             .map do |referral|
      {
        id: referral.id,
        name: referral.referee_display_name,
        status: referral.status,
        joined: time_ago(referral.created_at),
        earned: referral.bonus_awarded,
        percentage_earned: referral.percentage_earned.round(2)
      }
    end
  end

  def load_bonuses
    @bonus_structure = {
      first_bonus: SystemSetting.referral_first_bonus,
      subsequent_bonus: SystemSetting.referral_subsequent_bonus,
      max_count: SystemSetting.referral_max_count,
      max_bonus: SystemSetting.referral_max_bonus,
      percentage: SystemSetting.referral_percentage
    }
    
    @remaining_slots = [@bonus_structure[:max_count] - @stats[:total_referrals], 0].max
  end

  def time_ago(date)
    return 'N/A' unless date
    ApplicationController.helpers.time_ago_in_words(date) + ' ago'
  end
end
