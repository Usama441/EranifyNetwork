class NotificationsChannel < ApplicationCable::Channel
  def subscribed
    # Stream from a unique channel for the current user
    stream_for current_user
  end

  def unsubscribed
    # Cleanup when channel is unsubscribed
    stop_all_streams
  end

  # Mark a notification as read
  def mark_as_read(data)
    notification = current_user.notifications.find(data['id'])
    notification.mark_as_read!
    
    # Broadcast updated unread count
    NotificationsChannel.broadcast_to(
      current_user,
      {
        action: 'unread_count_update',
        unread_count: current_user.notifications.unread.count
      }
    )
  end

  # Mark all notifications as read
  def mark_all_read
    current_user.notifications.unread.update_all(read: true)
    
    # Broadcast updated unread count
    NotificationsChannel.broadcast_to(
      current_user,
      {
        action: 'unread_count_update',
        unread_count: 0
      }
    )
  end

  # Get unread count
  def unread_count
    transmit({
      action: 'unread_count_update',
      unread_count: current_user.notifications.unread.count
    })
  end
end