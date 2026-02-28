# Advertiser Dashboard Broadcast Job
# Broadcasts real-time updates to advertiser dashboard via Turbo Streams

class AdvertiserDashboardBroadcastJob < ApplicationJob
  queue_as :default

  def perform(user_id, section = :all)
    Rails.logger.info "=== BroadcastJob: Starting for user #{user_id}, section: #{section} ==="
    @user = User.find_by(id: user_id)
    
    if @user.nil?
      Rails.logger.warn "BroadcastJob: User not found!"
      return
    end
    
    Rails.logger.info "BroadcastJob: User found - #{@user.email} (role: #{@user.role})"
    
    unless @user&.advertiser? || @user&.admin?
      Rails.logger.warn "BroadcastJob: User is not advertiser/admin"
      return
    end
    
    Rails.logger.info "BroadcastJob: Broadcasting section #{section}"
    
    case section.to_sym
    when :stats
      broadcast_stats
    when :budget
      broadcast_budget
    when :tasks
      broadcast_tasks
    when :campaigns
      broadcast_campaigns
    when :pending_approvals
      broadcast_pending_approvals
    when :performance
      broadcast_performance
    when :all
      broadcast_all
    end
  end

  private

  def broadcast_stats
    stats = calculate_stats
    broadcast_update(:stats, 'dashboard_stats', 'advertiser/shared/stats_cards', stats: stats)
  end

  def broadcast_budget
    budget = calculate_budget
    broadcast_update(:budget, 'budget_card', 'advertiser/dashboard/budget_card', budget: budget)
  end

  def broadcast_tasks
    tasks = calculate_recent_tasks
    broadcast_update(:tasks, 'recent_tasks_card', 'advertiser/dashboard/recent_tasks_card', tasks: tasks)
  end

  def broadcast_campaigns
    campaign_stats = calculate_campaign_stats
    broadcast_update(:campaigns, 'campaign_overview_card', 'advertiser/dashboard/campaign_overview_card', campaign_stats: campaign_stats)
    
    top_campaigns = calculate_top_campaigns
    broadcast_update(:campaigns, 'top_campaigns_card', 'advertiser/dashboard/top_campaigns_card', campaigns: top_campaigns)
  end

  def broadcast_pending_approvals
    pending = calculate_pending_approvals
    broadcast_update(:tasks, 'pending_approvals_card', 'advertiser/dashboard/pending_approvals_card', pending: pending)
  end

  def broadcast_performance
    performance = calculate_performance
    broadcast_update(:stats, 'performance_chart_card', 'advertiser/dashboard/performance_chart_card', performance: performance)
  end

  def broadcast_all
    broadcast_stats
    broadcast_budget
    broadcast_tasks
    broadcast_campaigns
    broadcast_pending_approvals
    broadcast_performance
    
    # Also broadcast other cards
    broadcast_audience_reach
    broadcast_conversion_rate
    broadcast_account_status
    broadcast_support
  end

  def broadcast_audience_reach
    audience = calculate_audience_reach
    broadcast_update(:stats, 'audience_reach_card', 'advertiser/dashboard/audience_reach_card', audience: audience)
  end

  def broadcast_conversion_rate
    conversion = calculate_conversion_rate
    broadcast_update(:stats, 'conversion_rate_card', 'advertiser/dashboard/conversion_rate_card', conversion: conversion)
  end

  def broadcast_account_status
    status = calculate_account_status
    broadcast_update(:stats, 'account_status_card', 'advertiser/dashboard/account_status_card', status: status)
  end

  def broadcast_support
    support = calculate_support
    broadcast_update(:stats, 'support_card', 'advertiser/dashboard/support_card', support: support)
  end

  # Helper method to broadcast turbo stream updates
  def broadcast_update(stream_name, target_id, partial, locals = {})
    Rails.logger.debug "BroadcastJob: Rendering #{partial} for target #{target_id}"
    
    begin
      html = ApplicationController.renderer.render(
        partial: partial,
        locals: locals,
        layout: false
      )
      Rails.logger.debug "BroadcastJob: HTML rendered (#{html.length} chars)"
    rescue => e
      Rails.logger.error "BroadcastJob: Render error - #{e.message}"
      Rails.logger.error e.backtrace.first(3).join("\n")
      return
    end
    
    turbo_stream = turbo_stream_action(:update, target_id, html)
    
    channel_name = "advertiser_dashboard:#{@user.id}:#{stream_name}"
    Rails.logger.info "BroadcastJob: Broadcasting to #{channel_name}"
    
    ActionCable.server.broadcast(channel_name, turbo_stream)
    
    Rails.logger.info "BroadcastJob: Broadcast complete!"
  end

  def turbo_stream_action(action, target, content)
    {
      action: action,
      target: target,
      content: content
    }
  end

  # Data calculation methods - these will be replaced with actual database queries
  
  def calculate_stats
    {
      campaigns: active_campaigns_count,
      views: total_views,
      completions: total_completions,
      spend: total_spend
    }
  end

  def calculate_budget
    {
      available: available_budget,
      spent: monthly_spend
    }
  end

  def calculate_recent_tasks
    # Replace with actual Task query
    # Task.where(advertiser: @user).order(created_at: :desc).limit(5)
    []
  end

  def calculate_campaign_stats
    {
      active: active_campaigns_count,
      paused: paused_campaigns_count,
      completed: completed_campaigns_count,
      budget_used: budget_percentage_used
    }
  end

  def calculate_top_campaigns
    # Replace with actual Campaign query ordered by performance
    []
  end

  def calculate_pending_approvals
    {
      count: pending_approvals_count,
      submissions: total_submissions
    }
  end

  def calculate_performance
    {
      views: weekly_views,
      clicks: weekly_clicks,
      ctr: click_through_rate
    }
  end

  def calculate_audience_reach
    {
      total_reach: total_audience_reach,
      active_users: active_audience_users,
      age_group: primary_age_group,
      top_location: top_location
    }
  end

  def calculate_conversion_rate
    {
      rate: average_conversion_rate,
      trend: conversion_trend
    }
  end

  def calculate_account_status
    {
      level: @user.kyc_approved? ? 'Verified' : 'Pending',
      trust_score: 95
    }
  end

  def calculate_support
    {
      open_tickets: open_tickets_count,
      response_time: '2 hours'
    }
  end

  # Placeholder methods - implement based on actual models
  
  def active_campaigns_count
    Task.where(advertiser: @user, status: 'active').count
  rescue
    0
  end

  def paused_campaigns_count
    Task.where(advertiser: @user, status: 'paused').count
  rescue
    0
  end

  def completed_campaigns_count
    Task.where(advertiser: @user, status: 'completed').count
  rescue
    0
  end

  def total_views
    TaskCompletion.joins(:task).where(tasks: { advertiser: @user }).sum(:views)
  rescue
    0
  end

  def total_completions
    TaskCompletion.joins(:task).where(tasks: { advertiser: @user }).count
  rescue
    0
  end

  def total_spend
    0 # Implement based on your spending model
  end

  def budget_percentage_used
    0 # Implement based on budget model
  end

  def available_budget
    wallet = @user.wallet
    wallet&.balance || 0
  rescue
    0
  end

  def monthly_spend
    0 # Implement based on spending model
  end

  def weekly_views
    0 # Implement based on analytics
  end

  def weekly_clicks
    0 # Implement based on analytics
  end

  def click_through_rate
    return 0 if weekly_views.zero?
    ((weekly_clicks.to_f / weekly_views) * 100).round(1)
  end

  def total_audience_reach
    0 # Implement based on analytics
  end

  def active_audience_users
    0 # Implement based on analytics
  end

  def primary_age_group
    '18-34'
  end

  def top_location
    'Pakistan'
  end

  def average_conversion_rate
    0 # Implement based on analytics
  end

  def conversion_trend
    0 # Implement based on analytics
  end

  def pending_approvals_count
    TaskCompletion.joins(:task)
                  .where(tasks: { advertiser: @user }, status: 'pending')
                  .count
  rescue
    0
  end

  def total_submissions
    TaskCompletion.joins(:task).where(tasks: { advertiser: @user }).count
  rescue
    0
  end

  def open_tickets_count
    0 # Implement based on support ticket model
  end
end