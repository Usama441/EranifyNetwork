# Sends notifications to advertisers about task events
class AdvertiserNotificationJob < ApplicationJob
  queue_as :default

  def perform(advertiser_id:, event_type:, data: {})
    advertiser = User.find_by(id: advertiser_id)
    return unless advertiser

    case event_type
    when 'task_completed'
      notify_task_completed(advertiser, data)
    when 'task_approved'
      notify_task_approved(advertiser, data)
    when 'task_rejected'
      notify_task_rejected(advertiser, data)
    when 'budget_low'
      notify_budget_low(advertiser, data)
    when 'campaign_ended'
      notify_campaign_ended(advertiser, data)
    else
      Rails.logger.warn("Unknown advertiser notification type: #{event_type}")
    end
  end

  private

  def notify_task_completed(advertiser, data)
    task_id = data[:task_id]
    task_title = data[:task_title] || 'Task'
    points_awarded = data[:points_awarded]

    # Create notification
    Notification.create!(
      user: advertiser,
      title: 'Task Completed',
      message: "Your task '#{task_title}' was completed by a user. Points: #{points_awarded}",
      notification_type: 'task_completed',
      data: {
        task_id: task_id,
        completion_id: data[:completion_id],
        points_awarded: points_awarded,
        verification_method: data[:verification_method]
      }
    )

    # Broadcast to advertiser's notification channel
    broadcast_notification(advertiser.id, {
      type: 'task_completed',
      task_id: task_id,
      task_title: task_title,
      points_awarded: points_awarded,
      timestamp: Time.current.iso8601
    })
  end

  def notify_task_approved(advertiser, data)
    Notification.create!(
      user: advertiser,
      title: 'Task Approved',
      message: "Proof approved for task: #{data[:task_title]}",
      notification_type: 'task_approved',
      data: data
    )

    broadcast_notification(advertiser.id, {
      type: 'task_approved',
      task_id: data[:task_id],
      timestamp: Time.current.iso8601
    })
  end

  def notify_task_rejected(advertiser, data)
    Notification.create!(
      user: advertiser,
      title: 'Task Rejected',
      message: "Proof rejected for task: #{data[:task_title]}",
      notification_type: 'task_rejected',
      data: data
    )

    broadcast_notification(advertiser.id, {
      type: 'task_rejected',
      task_id: data[:task_id],
      reason: data[:reason],
      timestamp: Time.current.iso8601
    })
  end

  def notify_budget_low(advertiser, data)
    remaining = data[:remaining_balance]
    threshold = data[:threshold]

    Notification.create!(
      user: advertiser,
      title: 'Low Budget Warning',
      message: "Your campaign budget is running low. Remaining: #{remaining} points",
      notification_type: 'budget_low',
      priority: 'high',
      data: data
    )

    broadcast_notification(advertiser.id, {
      type: 'budget_low',
      remaining_balance: remaining,
      threshold: threshold,
      timestamp: Time.current.iso8601
    })
  end

  def notify_campaign_ended(advertiser, data)
    Notification.create!(
      user: advertiser,
      title: 'Campaign Ended',
      message: "Your campaign '#{data[:campaign_title]}' has ended",
      notification_type: 'campaign_ended',
      data: data
    )

    broadcast_notification(advertiser.id, {
      type: 'campaign_ended',
      campaign_id: data[:campaign_id],
      campaign_title: data[:campaign_title],
      total_completions: data[:total_completions],
      total_spent: data[:total_spent],
      timestamp: Time.current.iso8601
    })
  end

  def broadcast_notification(advertiser_id, data)
    ActionCable.server.broadcast(
      "advertiser_notifications:#{advertiser_id}",
      data
    )
  rescue => e
    Rails.logger.error("Failed to broadcast notification: #{e.message}")
  end
end