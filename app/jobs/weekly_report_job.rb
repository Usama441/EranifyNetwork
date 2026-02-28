class WeeklyReportJob < ApplicationJob
  queue_as :default

  def perform
    # Get all advertisers
    advertisers = User.where(role: 'advertiser')
    
    advertisers.find_each do |advertiser|
      generate_and_notify(advertiser)
    end
  end

  private

  def generate_and_notify(advertiser)
    # Check if advertiser has weekly reports enabled in preferences
    return unless weekly_reports_enabled?(advertiser)
    
    # Generate report data
    report_data = generate_report_data(advertiser)
    
    # Skip if no activity in the past week
    return if report_data.empty?
    
    # Create notification for weekly report
    Notification.create_weekly_report_notification(advertiser)
    
    # Optionally: Send email with report
    # AdvertiserWeeklyReportMailer.with(advertiser: advertiser, data: report_data).send_email.deliver_later
    
    Rails.logger.info "Weekly report notification sent to advertiser #{advertiser.id}"
  end

  def weekly_reports_enabled?(advertiser)
    # Check user preferences for weekly reports
    preference = advertiser.user_preference
    
    # If no preference record, default to true
    return true unless preference
    
    # Check if weekly_reports is enabled
    # Adjust the attribute name based on your UserPreference model
    preference.respond_to?(:weekly_reports?) ? preference.weekly_reports? : true
  end

  def generate_report_data(advertiser)
    start_date = 1.week.ago
    end_date = Time.current
    
    {
      period: { start: start_date, end: end_date },
      campaigns: campaign_stats(advertiser, start_date, end_date),
      tasks: task_stats(advertiser, start_date, end_date),
      spending: spending_stats(advertiser, start_date, end_date),
      engagement: engagement_stats(advertiser, start_date, end_date)
    }
  end

  def campaign_stats(advertiser, start_date, end_date)
    # Get campaign statistics for the week
    # Adjust based on your Campaign model
    
    {
      active: 0,
      completed: 0,
      total_impressions: 0,
      total_clicks: 0,
      average_ctr: 0
    }
  end

  def task_stats(advertiser, start_date, end_date)
    # Get task statistics for the week
    # Adjust based on your Task model
    
    tasks = advertiser.tasks.where(created_at: start_date..end_date)
    
    {
      total: tasks.count,
      completed: tasks.joins(:task_completions).distinct.count,
      total_completions: TaskCompletion.joins(:task).where(tasks: { advertiser_id: advertiser.id }).where(created_at: start_date..end_date).count
    }
  end

  def spending_stats(advertiser, start_date, end_date)
    # Get spending statistics for the week
    # Adjust based on your transaction/wallet model
    
    {
      total_spent: 0,
      budget_remaining: 0,
      deposits: 0
    }
  end

  def engagement_stats(advertiser, start_date, end_date)
    # Get engagement statistics for the week
    
    {
      top_performing_task: nil,
      best_day: nil,
      total_reach: 0
    }
  end
end