# frozen_string_literal: true

module Advertiser
  # Service to fetch and aggregate all dashboard data for an advertiser
  # Uses caching to optimize repeated queries
  class DashboardDataService
    CACHE_TTL = 5.minutes

    # Data structure for all dashboard data
    DashboardData = Struct.new(
      # Main stats
      :stats,
      # Campaign overview
      :campaign_stats,
      # Budget info
      :budget,
      # Performance metrics
      :performance,
      # Recent and top items
      :recent_tasks,
      :top_campaigns,
      # Audience metrics
      :audience,
      # Conversion metrics
      :conversion,
      # Pending approvals
      :pending,
      # Account status
      :account_status,
      # Support info
      :support,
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
      Rails.cache.delete("advertiser_dashboard:#{user_id}")
    end

    private

    attr_reader :user

    # ============================================
    # MAIN DATA BUILDERS
    # ============================================

    def build_dashboard_data
      DashboardData.new(
        stats: build_stats,
        campaign_stats: build_campaign_stats,
        budget: build_budget,
        performance: build_performance,
        recent_tasks: build_recent_tasks,
        top_campaigns: build_top_campaigns,
        audience: build_audience,
        conversion: build_conversion,
        pending: build_pending,
        account_status: build_account_status,
        support: build_support
      )
    end

    # ============================================
    # STATS CARD DATA
    # ============================================

    def build_stats
      {
        campaigns: active_campaigns_count,
        views: total_views,
        completions: total_completions,
        spend: total_spend
      }
    end

    def active_campaigns_count
      @active_campaigns_count ||= base_tasks_query.where(status: 'active').count
    end

    def paused_campaigns_count
      @paused_campaigns_count ||= base_tasks_query.where(status: 'paused').count
    end

    def completed_campaigns_count
      @completed_campaigns_count ||= base_tasks_query.where(status: 'completed').count
    end

    def total_views
      @total_views ||= TaskCompletion.joins(:task)
                                     .where(tasks: { advertiser_id: user.id })
                                     .sum(:views_count)
    rescue StandardError
      0
    end

    def total_completions
      @total_completions ||= TaskCompletion.joins(:task)
                                           .where(tasks: { advertiser_id: user.id })
                                           .count
    end

    def total_spend
      @total_spend ||= wallet&.transactions
                             &.where(transaction_type: 'debit')
                             &.sum(:amount) || 0
    end

    # ============================================
    # CAMPAIGN OVERVIEW
    # ============================================

    def build_campaign_stats
      {
        active: active_campaigns_count,
        paused: paused_campaigns_count,
        completed: completed_campaigns_count,
        budget_used: budget_percentage_used
      }
    end

    def budget_percentage_used
      return 0 if monthly_budget.zero?

      ((monthly_spend.to_f / monthly_budget) * 100).round(1)
    end

    # ============================================
    # BUDGET DATA
    # ============================================

    def build_budget
      {
        available: available_budget,
        spent: monthly_spend
      }
    end

    def available_budget
      @available_budget ||= wallet&.balance || 0
    end

    def monthly_spend
      @monthly_spend ||= begin
        return 0 unless wallet

        wallet.transactions
              .where(transaction_type: 'debit', created_at: Time.current.beginning_of_month..Time.current)
              .sum(:amount)
      end
    end

    def monthly_budget
      @monthly_budget ||= base_tasks_query.sum(:total_budget)
    end

    # ============================================
    # PERFORMANCE DATA
    # ============================================

    def build_performance
      {
        views: weekly_views,
        clicks: weekly_clicks,
        ctr: click_through_rate
      }
    end

    def weekly_views
      @weekly_views ||= task_completions_last(7.days).count
    end

    def weekly_clicks
      @weekly_clicks ||= task_completions_last(7.days).where(status: 'approved').count
    end

    def click_through_rate
      return 0 if weekly_views.zero?

      ((weekly_clicks.to_f / weekly_views) * 100).round(2)
    end

    # ============================================
    # RECENT & TOP ITEMS
    # ============================================

    def build_recent_tasks
      base_tasks_query
        .left_joins(:task_completions)
        .select('tasks.*, COUNT(task_completions.id) as completions_count')
        .group('tasks.id')
        .order(created_at: :desc)
        .limit(5)
        .map { |task| task_to_hash(task) }
    end

    def build_top_campaigns
      base_tasks_query
        .where(status: %w[active paused])
        .left_joins(:task_completions)
        .group(:id)
        .order('COUNT(task_completions.id) DESC')
        .limit(4)
        .map { |task| campaign_to_hash(task) }
    end

    def task_to_hash(task)
      {
        id: task.id,
        name: task.title,
        campaign: task.title,
        completions: task.completions_count || 0,
        status: task.status,
        icon_bg: PlatformColors.background(task.platform),
        icon_color: PlatformColors.color(task.platform)
      }
    end

    def campaign_to_hash(task)
      completions = task.task_completions.count
      {
        name: task.title,
        views: completions,
        ctr: completions.positive? ? ((task.reward_points.to_f / completions) * 10).round(2) : 0,
        trend: calculate_trend(task)
      }
    end

    def calculate_trend(task)
      this_week = task.task_completions.where(created_at: 7.days.ago..Time.current).count
      last_week = task.task_completions.where(created_at: 14.days.ago..7.days.ago).count

      return 0 if last_week.zero?

      (((this_week - last_week).to_f / last_week) * 100).round(2)
    end

    # ============================================
    # AUDIENCE DATA
    # ============================================

    def build_audience
      {
        total_reach: total_audience_reach,
        active_users: active_audience_users,
        age_group: '18-34', # Default - would require user demographics
        top_location: 'Pakistan' # Default - would require location tracking
      }
    end

    def total_audience_reach
      @total_audience_reach ||= TaskCompletion.joins(:task)
                                              .where(tasks: { advertiser_id: user.id })
                                              .distinct
                                              .count(:user_id)
    end

    def active_audience_users
      @active_audience_users ||= TaskCompletion.joins(:task)
                                               .where(tasks: { advertiser_id: user.id })
                                               .where(created_at: 30.days.ago..Time.current)
                                               .distinct
                                               .count(:user_id)
    end

    # ============================================
    # CONVERSION DATA
    # ============================================

    def build_conversion
      {
        rate: average_conversion_rate,
        trend: conversion_trend
      }
    end

    def average_conversion_rate
      total_tasks = base_tasks_query.count
      return 0 if total_tasks.zero?

      total_approved = TaskCompletion.joins(:task)
                                     .where(tasks: { advertiser_id: user.id })
                                     .where(status: 'approved')
                                     .count

      ((total_approved.to_f / total_tasks) * 10).round(2)
    end

    def conversion_trend
      this_month = task_completions_in_month(Time.current).count
      last_month = task_completions_in_month(1.month.ago).count

      return 0 if last_month.zero?

      (((this_month - last_month).to_f / last_month) * 100).round(2)
    end

    # ============================================
    # PENDING APPROVALS
    # ============================================

    def build_pending
      {
        count: pending_approvals_count,
        submissions: total_submissions
      }
    end

    def pending_approvals_count
      @pending_approvals_count ||= TaskCompletion.joins(:task)
                                                 .where(tasks: { advertiser_id: user.id }, status: 'pending')
                                                 .count
    end

    def total_submissions
      @total_submissions ||= TaskCompletion.joins(:task)
                                           .where(tasks: { advertiser_id: user.id })
                                           .count
    end

    # ============================================
    # ACCOUNT STATUS
    # ============================================

    def build_account_status
      {
        level: account_level,
        trust_score: trust_score
      }
    end

    def account_level
      return 'Verified' if user.respond_to?(:kyc_approved?) && user.kyc_approved?
      return 'Pending' if user.respond_to?(:kyc_submitted?) && user.kyc_submitted?
      return user.kyc_status&.capitalize if user.respond_to?(:kyc_status) && user.kyc_status.present?

      'Unverified'
    end

    def trust_score
      base_score = 50
      completed = completed_campaigns_count
      total = base_tasks_query.count

      return base_score if total.zero?

      completion_rate = (completed.to_f / total) * 100
      (base_score + (completion_rate * 0.5)).round
    end

    # ============================================
    # SUPPORT DATA
    # ============================================

    def build_support
      {
        open_tickets: open_tickets_count,
        response_time: '2 hours' # Default - would require tracking
      }
    end

    def open_tickets_count
      return 0 unless defined?(SupportTicket)

      SupportTicket.where(user: user, status: 'open').count
    rescue StandardError
      0
    end

    # ============================================
    # HELPER METHODS
    # ============================================

    def base_tasks_query
      Task.where(advertiser_id: user.id)
    end

    def wallet
      @wallet ||= user.wallet
    end

    def task_completions_last(duration)
      TaskCompletion.joins(:task)
                    .where(tasks: { advertiser_id: user.id })
                    .where(created_at: duration.ago..Time.current)
    end

    def task_completions_in_month(date)
      TaskCompletion.joins(:task)
                    .where(tasks: { advertiser_id: user.id })
                    .where(created_at: date.beginning_of_month..date.end_of_month)
    end

    def cache_key
      "advertiser_dashboard:#{user.id}"
    end
  end

  # Platform color constants - extracted for reuse
  module PlatformColors
    COLORS = {
      'instagram' => '#E1306C',
      'youtube' => '#FF0000',
      'tiktok' => '#000000',
      'facebook' => '#1877F2',
      'twitter' => '#1DA1F2',
      'x' => '#1DA1F2',
      'linkedin' => '#0A66C2',
      'website' => '#6B7280',
      'android' => '#3DDC84',
      'ios' => '#147EFB',
      'google_maps' => '#34A853'
    }.freeze

    BACKGROUNDS = {
      'instagram' => 'rgba(225, 48, 108, 0.1)',
      'youtube' => 'rgba(255, 0, 0, 0.1)',
      'tiktok' => 'rgba(0, 0, 0, 0.1)',
      'facebook' => 'rgba(24, 119, 242, 0.1)',
      'twitter' => 'rgba(29, 161, 242, 0.1)',
      'x' => 'rgba(29, 161, 242, 0.1)',
      'linkedin' => 'rgba(10, 102, 194, 0.1)',
      'website' => 'rgba(107, 114, 128, 0.1)',
      'android' => 'rgba(61, 220, 132, 0.1)',
      'ios' => 'rgba(20, 126, 251, 0.1)',
      'google_maps' => 'rgba(52, 168, 83, 0.1)'
    }.freeze

    def self.color(platform)
      COLORS[platform&.downcase] || '#6B7280'
    end

    def self.background(platform)
      BACKGROUNDS[platform&.downcase] || 'rgba(107, 114, 128, 0.1)'
    end
  end
end