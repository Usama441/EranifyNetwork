module Verification
  class FraudDetectionService
    attr_reader :risk_score, :risk_factors

    # Configurable thresholds - can be adjusted via ENV without code changes
    IP_WINDOW = ENV.fetch("FRAUD_IP_WINDOW_HOURS", 24).to_i.hours
    IP_THRESHOLD = ENV.fetch("FRAUD_IP_THRESHOLD", 3).to_i

    def initialize(user, task, params = {})
      @user = user
      @task = task
      @params = params
      @risk_score = 0
      @risk_factors = []
    end

    # Main method to check for fraud
    def analyze
      analyze_ip_address
      analyze_device_fingerprint
      analyze_user_pattern
      analyze_task_pattern
      analyze_timing_patterns

      {
        safe?: safe?,
        risk_score: risk_score,
        risk_level: risk_level,
        risk_factors: risk_factors,
        recommendation: recommendation
      }
    end

    private

    def analyze_ip_address
      ip = @params[:ip_address]
      return unless ip.present?

      # Check for VPN/Proxy
      if vpn_or_proxy?(ip)
        @risk_score += 30
        @risk_factors << "VPN/Proxy detected"
      end

      # Check for suspicious IP location
      if suspicious_location?(ip)
        @risk_score += 15
        @risk_factors << "Suspicious IP location"
      end

      # Check for multiple accounts from same IP (with time window)
      # Uses task_completions.ip_address instead of non-existent users.last_sign_in_ip
      accounts_from_ip = TaskCompletion
        .where(ip_address: ip)
        .where(created_at: IP_WINDOW.ago..Time.current)
        .distinct
        .count(:user_id)
        
      if accounts_from_ip > IP_THRESHOLD
        @risk_score += 25
        @risk_factors << "Multiple accounts from same IP (#{accounts_from_ip})"
      end

      # Check for rapid IP changes
      if rapid_ip_changes?
        @risk_score += 20
        @risk_factors << "Rapid IP address changes detected"
      end
    end

    def analyze_device_fingerprint
      fingerprint = @params[:device_fingerprint]
      return unless fingerprint.present?

      # Check for multiple accounts on same device
      devices_using_fingerprint = TaskCompletion.joins(:user)
        .where('task_completions.device_fingerprint = ?', fingerprint)
        .where.not(user: @user)
        .distinct.count(:user_id)

      if devices_using_fingerprint > 2
        @risk_score += 35
        @risk_factors << "Multiple accounts on same device (#{devices_using_fingerprint + 1})"
      end

      # Check for emulator/simulator
      if emulator_detected?(fingerprint)
        @risk_score += 40
        @risk_factors << "Emulator/Simulator detected"
      end
    end

    def analyze_user_pattern
      return unless @user.present?

      # New account with high activity
      if @user.created_at > 24.hours.ago && @user.task_completions.count > 10
        @risk_score += 25
        @risk_factors << "New account with high activity"
      end

      # Very high completion rate
      completions = @user.task_completions.count
      rejections = @user.task_completions.rejected.count
      if completions > 5 && (rejections.to_f / completions) < 0.05
        @risk_score += 10
        @risk_factors << "Suspiciously high success rate"
      end

      # Multiple completions of same task type in short time
      recent_similar = TaskCompletion.joins(:task)
        .where(user: @user, tasks: { verification_type: @task.verification_type })
        .where('task_completions.created_at > ?', 1.hour.ago)
        .count

      if recent_similar > 5
        @risk_score += 20
        @risk_factors << "Rapid completions of same task type"
      end
    end

    def analyze_task_pattern
      return unless @task.present?

      # Check for unusual completion rate on this task
      # Use max_users as daily limit if available (Task doesn't have daily_budget attribute)
      daily_limit = @task.max_users
      
      if daily_limit.present? && 
         @task.task_completions.where('created_at > ?', 1.hour.ago).count > daily_limit
        @risk_score += 15
        @risk_factors << "Task exceeding daily limit rapidly"
      end
    end

    def analyze_timing_patterns
      # Check for robotic timing patterns
      recent_completions = @user&.task_completions&.where('created_at > ?', 10.minutes.ago)&.pluck(:created_at)
      
      if recent_completions && recent_completions.length >= 3
        intervals = []
        recent_completions.each_cons(2) { |a, b| intervals << (b - a).abs }
        
        avg_interval = intervals.sum / intervals.length
        variance = intervals.map { |i| (i - avg_interval)**2 }.sum / intervals.length
        
        # Very low variance indicates robotic behavior
        if variance < 2 && avg_interval < 60
          @risk_score += 30
          @risk_factors << "Robotic timing pattern detected"
        end
      end
    end

    def vpn_or_proxy?(ip)
      # This would typically use an external service
      # For now, implement basic checks
      false
    end

    def suspicious_location?(ip)
      # Would check against GeoIP database
      # Return true for high-risk countries or impossible locations
      false
    end

    def rapid_ip_changes?
      return false unless @user.present?
      
      recent_ips = @user.task_completions
        .where('created_at > ?', 1.hour.ago)
        .distinct.pluck(:ip_address)
      
      recent_ips.length > 3
    end

    def emulator_detected?(fingerprint)
      # Check for common emulator signatures
      emulator_signatures = ['generic', 'emulator', 'simulator', 'sdk', 'android-x86']
      emulator_signatures.any? { |sig| fingerprint.to_s.downcase.include?(sig) }
    end

    def safe?
      risk_score < 50
    end

    def risk_level
      case risk_score
      when 0..20 then 'low'
      when 21..50 then 'medium'
      when 51..80 then 'high'
      else 'critical'
      end
    end

    def recommendation
      case risk_level
      when 'low'
        'auto_verify'
      when 'medium'
        'manual_review'
      when 'high'
        'manual_review_with_caution'
      when 'critical'
        'reject'
      end
    end

    class << self
      # Quick fraud check for controller use
      def quick_check(user, task, params = {})
        new(user, task, params).analyze
      end

      # Block user if fraud detected
      def flag_user!(user, reason:)
        user.update!(fraud_flagged: true, fraud_reason: reason)
        # Optionally suspend account
        # user.suspend! if user.fraud_flags.count > 3
      end
    end
  end
end