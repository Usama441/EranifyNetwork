# frozen_string_literal: true

module Earner
  # Service to fetch and aggregate all dashboard data for an earner
  # Uses caching to optimize repeated queries
  class DashboardDataService
    CACHE_TTL = 5.minutes

    # Data structure for all dashboard data
    DashboardData = Struct.new(
      :stats,
      :recent_tasks,
      :withdrawal_history,
      :referral_stats,
      :recent_referrals,
      :streak_data,
      :top_earners,
      :task_analytics,
      :task_type_analytics,
      :task_queue,
      :withdrawal_goal,
      keyword_init: true
    )

    def initialize(user)
      @user = user
    end

    def call
      Rails.cache.fetch(cache_key, expires_in: CACHE_TTL) do
        build_dashboard_data
      end
    end

    # Clear cache when data changes
    def self.clear_cache(user_id)
      Rails.cache.delete("earner_dashboard:#{user_id}")
    end

    private

    attr_reader :user

    # ============================================
    # MAIN DATA BUILDER
    # ============================================

    def build_dashboard_data
      DashboardData.new(
        stats: build_stats,
        recent_tasks: build_recent_tasks,
        withdrawal_history: build_withdrawal_history,
        referral_stats: build_referral_stats,
        recent_referrals: build_recent_referrals,
        streak_data: build_streak_data,
        top_earners: build_top_earners,
        task_analytics: build_task_analytics,
        task_type_analytics: build_task_type_analytics,
        task_queue: build_task_queue,
        withdrawal_goal: build_withdrawal_goal
      )
    end

    # ============================================
    # STATS
    # ============================================

    def build_stats
      {
        points: user.total_points,
        balance: user.balance.round(2),
        tasks_today: user.tasks_completed_today,
        pending: user.pending_task_count
      }
    end

    # ============================================
    # RECENT TASKS
    # ============================================

    def build_recent_tasks
      user.task_completions
          .includes(:task)
          .recent
          .limit(5)
          .map { |completion| task_completion_hash(completion) }
    end

    def task_completion_hash(completion)
      {
        id: completion.id,
        title: completion.task&.title || 'Unknown Task',
        status: completion.status.titleize,
        points: completion.points_awarded || completion.task&.reward_points || 0,
        date: format_date(completion.completed_at),
        status_class: completion.status_badge_class
      }
    end

    # ============================================
    # WITHDRAWAL HISTORY
    # ============================================

    def build_withdrawal_history
      user.withdrawals
          .recent
          .limit(3)
          .map { |withdrawal| withdrawal_hash(withdrawal) }
    end

    def withdrawal_hash(withdrawal)
      {
        id: withdrawal.id,
        method: withdrawal.payment_method.titleize,
        amount: withdrawal.amount,
        status: withdrawal.status,
        date: withdrawal.created_at.strftime('%b %d, %Y'),
        icon: PaymentMethodIcon.icon(withdrawal.payment_method)
      }
    end

    # ============================================
    # REFERRAL STATS
    # ============================================

    def build_referral_stats
      {
        total: user.total_referrals,
        active: user.active_referrals,
        earned: user.referral_earnings.round(2)
      }
    end

    def build_recent_referrals
      user.referrals_made
          .includes(:referee)
          .order(created_at: :desc)
          .limit(3)
          .map { |referral| referral_hash(referral) }
    end

    def referral_hash(referral)
      {
        id: referral.id,
        name: referral.referee_display_name,
        status: referral.status,
        date: time_ago(referral.created_at)
      }
    end

    # ============================================
    # STREAK DATA
    # ============================================

    def build_streak_data
      streak = user.streak
      {
        current: streak&.current_streak || 0,
        longest: streak&.longest_streak || 0,
        week: streak&.week_display || [],
        bonus_percentage: streak&.current_bonus_percentage || 0,
        active: streak&.active? || false
      }
    end

    # ============================================
    # TOP EARNERS (LEADERBOARD)
    # ============================================

    def build_top_earners
      Rails.cache.fetch('leaderboard_all_time', expires_in: 1.hour) do
        User.joins(:wallet)
            .where(role: 'earner')
            .select('users.*, wallets.total_earned as total_earnings')
            .order('total_earnings DESC')
            .limit(5)
            .map { |u| top_earner_hash(u) }
      end
    end

    def top_earner_hash(user)
      {
        id: user.id,
        name: user.display_name,
        earned: user.total_earnings.round(2),
        avatar: user.full_name.split.map(&:first).join.upcase[0..1]
      }
    end

    # ============================================
    # TASK ANALYTICS
    # ============================================

    def build_task_analytics
      completions = user.task_completions
      {
        approved: completions.approved.count,
        pending: completions.pending.count,
        rejected: completions.rejected.count,
        total_earned: user.balance.round(2),
        this_week: weekly_points(completions)
      }
    end

    def weekly_points(completions)
      completions.approved
                  .where('reviewed_at >= ?', Date.current.beginning_of_week)
                  .sum(:points_awarded)
    end

    def build_task_type_analytics
      completions = user.task_completions
      calculate_task_type_breakdown(completions)
    end

    def calculate_task_type_breakdown(completions)
      total = completions.approved.count
      return [] if total.zero?

      type_counts = completions.approved
                               .joins(:task)
                               .group('tasks.task_type')
                               .count

      type_counts.map do |task_type, count|
        {
          type: task_type,
          label: task_type.titleize,
          count: count,
          percentage: ((count.to_f / total) * 100).round,
          color: TaskTypeColors.color(task_type)
        }
      end.sort_by { |t| -t[:count] }.first(4)
    end

    # ============================================
    # TASK QUEUE
    # ============================================

    def build_task_queue
      completed_task_ids = user.task_completions.pluck(:task_id)
      available_tasks = Task.active.available.where.not(id: completed_task_ids)

      total_tasks = available_tasks.count
      total_potential = available_tasks.sum(:reward_points)

      {
        total_tasks: total_tasks,
        potential_earnings: (total_potential / 10.0).round(2),
        high_reward_percentage: calculate_high_reward_percentage(available_tasks, total_tasks, total_potential),
        updated_at: time_ago(Task.maximum(:updated_at) || Time.current)
      }
    end

    def calculate_high_reward_percentage(tasks, total_tasks, total_potential)
      return 0 if total_tasks.zero?

      avg_reward = total_potential / total_tasks
      high_reward_count = tasks.where('reward_points > ?', avg_reward).count
      ((high_reward_count.to_f / total_tasks) * 100).round
    end

    # ============================================
    # WITHDRAWAL GOAL
    # ============================================

    def build_withdrawal_goal
      min_withdrawal = SystemSetting.minimum_withdrawal_amount
      current_balance = user.balance
      progress_percentage = calculate_progress(current_balance, min_withdrawal)

      {
        current_balance: current_balance.round(2),
        min_withdrawal: min_withdrawal,
        progress_percentage: [progress_percentage, 100].min,
        can_withdraw: current_balance >= min_withdrawal,
        remaining: [min_withdrawal - current_balance, 0].max.round(2)
      }
    end

    def calculate_progress(current, target)
      return 0 if target.zero?
      ((current / target) * 100).round
    end

    # ============================================
    # HELPER METHODS
    # ============================================

    def format_date(date)
      return 'N/A' unless date

      if date.today?
        "Today, #{date.strftime('%I:%M %p')}"
      elsif date.yesterday?
        'Yesterday'
      else
        date.strftime('%b %d, %Y')
      end
    end

    def time_ago(date)
      ApplicationController.helpers.time_ago_in_words(date) + ' ago'
    end

    def cache_key
      "earner_dashboard:#{user.id}"
    end
  end

  # Task type colors - extracted for reuse
  module TaskTypeColors
    COLORS = {
      'social' => 'var(--color-info)',
      'video' => 'var(--color-accent)',
      'app' => 'var(--color-primary)',
      'website' => 'var(--color-success)',
      'survey' => 'var(--color-warning)'
    }.freeze

    def self.color(task_type)
      COLORS[task_type] || 'var(--color-secondary)'
    end
  end

  # Payment method icons - extracted for reuse
  module PaymentMethodIcon
    ICONS = {
      'easypaisa' => 'easypaisa.png',
      'jazzcash' => 'jazzcash.png',
      'bank' => 'bank.jpg',
      'usdt' => 'usdt.png'
    }.freeze

    def self.icon(method)
      ICONS[method] || 'bank.jpg'
    end
  end
end