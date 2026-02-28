# frozen_string_literal: true

module Campaign
  # Calculates costs and budgets for campaign wizard
  # Uses Rails.cache for performance optimization
  class CostCalculator
    # Cache key for cost rates
    CACHE_KEY = 'campaign_cost_rates'
    CACHE_TTL = 10.minutes

    # Get cost rates from cache or database
    # Returns hash with action as key and points as value
    # Default points is 5 if action not found
    def self.cost_rates
      Rails.cache.fetch(CACHE_KEY, expires_in: CACHE_TTL) do
        Hash.new(5).tap do |hash|
          TaskAction.pluck(:action, :default_points).each do |action, points|
            hash[action] = points
          end
        end
      end
    end

    # Clear the cost rates cache (called when TaskAction changes)
    def self.clear_cache
      Rails.cache.delete(CACHE_KEY)
    end

    # Calculate average cost rate for given task types
    # @param task_types [Array<String>] array of task action types
    # @return [Float] average cost per action
    def self.cost_rate_for(task_types)
      return 0 if task_types.blank?

      rates = task_types.map { |t| cost_rates[t] || 5 }
      (rates.sum.to_f / rates.size).round(2)
    end

    # Calculate total budget for campaign
    # @param task_types [Array<String>] array of task action types
    # @param total_users [Integer] total number of users
    # @return [Float] total budget in points
    def self.total_budget(task_types, total_users)
      cost_rate_for(task_types) * total_users.to_i
    end

    # Auto-calculate daily limit based on dates and total users
    # @param total_users [Integer] total number of users
    # @param start_date [String, Date] campaign start date
    # @param end_date [String, Date] campaign end date
    # @return [Integer] calculated daily limit
    def self.daily_limit(total_users, start_date, end_date)
      return nil if total_users.blank? || start_date.blank? || end_date.blank?

      Task.calculate_daily_limit(total_users, start_date, end_date)
    end

    # Get allowed task types for a platform
    # @param platform_name [String] name of the platform
    # @return [Array<String>] allowed task action types
    def self.allowed_task_types_for(platform_name)
      return [] if platform_name.blank?

      platform = Platform.find_by(name: platform_name)
      return [] unless platform

      platform.task_actions.active.pluck(:action)
    end
  end
end