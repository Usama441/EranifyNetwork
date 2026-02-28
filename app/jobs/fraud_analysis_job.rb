# Background job for analyzing suspicious activity patterns
class FraudAnalysisJob < ApplicationJob
  queue_as :low

  def perform(user_id = nil, options = {})
    if user_id.present?
      analyze_single_user(user_id)
    else
      analyze_all_patterns(options)
    end
  end

  private

  # Analyze a single user for fraud patterns
  def analyze_single_user(user_id)
    user = User.find_by(id: user_id)
    return unless user

    result = Verification::FraudDetectionService.quick_check(
      user,
      nil,
      { ip_address: user.last_sign_in_ip }
    )

    if result[:risk_level] == 'critical'
      flag_user(user, result[:risk_factors])
    end
  end

  # Analyze all patterns (scheduled job)
  def analyze_all_patterns(options = {})
    analyze_rapid_completions
    analyze_duplicate_ips
    analyze_device_patterns
    analyze_timing_patterns
  end

  # Find users with suspiciously rapid task completions
  def analyze_rapid_completions
    suspicious_users = TaskCompletion
      .where('created_at > ?', 1.hour.ago)
      .group(:user_id)
      .having('COUNT(*) > ?', 20)
      .pluck(:user_id)

    suspicious_users.each do |user_id|
      user = User.find_by(id: user_id)
      next unless user

      completions = user.task_completions.where('created_at > ?', 1.hour.ago)
      
      if robotic_pattern?(completions)
        flag_user(user, ["Robotic completion pattern detected: #{completions.count} tasks in 1 hour"])
      end
    end
  end

  # Find multiple accounts using same IP
  def analyze_duplicate_ips
    suspicious_ips = User
      .where('created_at > ?', 7.days.ago)
      .group(:last_sign_in_ip)
      .having('COUNT(*) > ?', 3)
      .pluck(:last_sign_in_ip)

    suspicious_ips.each do |ip|
      users = User.where(last_sign_in_ip: ip)
      
      # Check if these users are completing each other's referral tasks
      if referral_abuse?(users)
        users.each do |user|
          flag_user(user, ["Multiple accounts from IP: #{ip}"])
        end
      end
    end
  end

  # Find device fingerprint patterns
  def analyze_device_patterns
    suspicious_devices = TaskCompletion
      .where('created_at > ?', 24.hours.ago)
      .where.not(device_fingerprint: nil)
      .group(:device_fingerprint)
      .having('COUNT(DISTINCT user_id) > ?', 2)
      .pluck(:device_fingerprint)

    suspicious_devices.each do |fingerprint|
      user_ids = TaskCompletion
        .where(device_fingerprint: fingerprint)
        .distinct
        .pluck(:user_id)

      User.where(id: user_ids).each do |user|
        flag_user(user, ["Multiple accounts on same device"])
      end
    end
  end

  # Analyze timing patterns for robotic behavior
  def analyze_timing_patterns
    TaskCompletion
      .where('created_at > ?', 1.hour.ago)
      .group(:user_id)
      .having('COUNT(*) >= ?', 5)
      .pluck(:user_id)
      .each do |user_id|

      completions = TaskCompletion
        .where(user_id: user_id)
        .where('created_at > ?', 1.hour.ago)
        .order(:created_at)
        .pluck(:created_at)

      if robotic_timing?(completions)
        user = User.find_by(id: user_id)
        flag_user(user, ["Robotic timing pattern detected"])
      end
    end
  end

  private

  def robotic_pattern?(completions)
    return false if completions.count < 5

    # Check for consistent intervals
    intervals = []
    timestamps = completions.pluck(:created_at).sort
    timestamps.each_cons(2) { |a, b| intervals << (b - a) }

    return false if intervals.empty?

    avg_interval = intervals.sum / intervals.length
    variance = intervals.map { |i| (i - avg_interval)**2 }.sum / intervals.length

    # Very low variance indicates robotic behavior
    variance < 5 && avg_interval < 120
  end

  def robotic_timing?(timestamps)
    return false if timestamps.length < 5

    intervals = []
    timestamps.each_cons(2) { |a, b| intervals << (b - a).to_i }

    avg = intervals.sum / intervals.length
    variance = intervals.map { |i| (i - avg)**2 }.sum / intervals.length

    # Variance less than 10 seconds is suspicious
    variance < 10
  end

  def referral_abuse?(users)
    return false if users.count < 2

    user_ids = users.pluck(:id)
    
    # Check if users are referring each other
    referrals = Referral.where(referrer_id: user_ids, referred_id: user_ids)
    
    referrals.exists?
  end

  def flag_user(user, reasons)
    return if user.fraud_flagged?

    Rails.logger.warn("FRAUD ALERT: User #{user.id} flagged - #{reasons.join(', ')}")

    user.update!(
      fraud_flagged: true,
      fraud_reason: reasons.join('; ')
    )

    # Optionally send notification to admin
    AdminNotificationJob.perform_later(
      event_type: 'fraud_detected',
      data: {
        user_id: user.id,
        reasons: reasons,
        timestamp: Time.current.iso8601
      }
    )
  end
end