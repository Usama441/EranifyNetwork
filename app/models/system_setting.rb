class SystemSetting < ApplicationRecord
  # Validations
  validates :key, presence: true, uniqueness: true

  # Get setting value by key
  def self.get(key, default = nil)
    setting = find_by(key: key)
    return default unless setting

    case setting.data_type
    when 'integer'
      setting.value.to_i
    when 'float'
      setting.value.to_f
    when 'boolean'
      %w[true 1 yes].include?(setting.value.to_s.downcase)
    when 'json'
      JSON.parse(setting.value) rescue setting.value
    else
      setting.value
    end
  end

  # Set setting value
  def self.set(key, value, data_type = 'string', description = nil)
    setting = find_or_initialize_by(key: key)
    setting.value = value.to_s
    setting.data_type = data_type
    setting.description = description if description
    setting.save!
    setting
  end

  # Convenience methods for common settings
  def self.minimum_withdrawal_amount
    get('minimum_withdrawal_amount', 500)
  end

  def self.points_to_rupee_rate
    get('points_to_rupee_rate', 10)
  end

  def self.referral_first_bonus
    get('referral_first_bonus', 20)
  end

  def self.referral_subsequent_bonus
    get('referral_subsequent_bonus', 40)
  end

  def self.referral_max_count
    get('referral_max_count', 10)
  end

  def self.referral_max_bonus
    get('referral_max_bonus', 1000)
  end

  def self.referral_percentage
    get('referral_percentage', 1.2)
  end

  def self.task_approval_mode
    get('task_approval_mode', 'manual')
  end

  def self.streak_bonus_thresholds
    get('streak_bonus_thresholds', { '7' => 50, '14' => 100, '30' => 500 })
  end
end
