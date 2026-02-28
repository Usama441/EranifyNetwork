class NotificationBroadcastJob < ApplicationJob
  queue_as :default

  def perform(notification)
    # Broadcast to the specific user's notification channel
    NotificationsChannel.broadcast_to(
      notification.user,
      {
        id: notification.id,
        title: notification.title,
        message: notification.message,
        type: notification.notification_type,
        priority: notification.priority,
        link: notification.link,
        icon_svg: notification.icon_svg,
        color: notification.color,
        bg_class: notification.bg_class,
        text_class: notification.text_class,
        time_ago: notification.time_ago,
        read: notification.read,
        unread_count: Notification.unread_count_for(notification.user)
      }
    )
  end
end