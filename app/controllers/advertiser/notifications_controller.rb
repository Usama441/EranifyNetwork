class Advertiser::NotificationsController < ApplicationController
  before_action :authenticate_user!
  before_action :require_advertiser!
  before_action :set_notification, only: [:show, :mark_as_read, :destroy]

  # GET /advertiser/notifications
  def index
    @notifications = current_user.notifications
                                  .for_advertiser
                                  .or(current_user.notifications.where(notification_type: 'system'))
                                  .recent
                                  .page(params[:page])
                                  .per(20)

    @unread_count = current_user.notifications.unread.count

    respond_to do |format|
      format.html
      format.json { render json: notifications_json }
      format.turbo_stream
    end
  end

  # GET /advertiser/notifications/:id
  def show
    @notification.mark_as_read! unless @notification.read?
    
    respond_to do |format|
      format.html
      format.json { render json: notification_json(@notification) }
    end
  end

  # POST /advertiser/notifications/:id/mark_as_read
  def mark_as_read
    @notification.mark_as_read!
    
    respond_to do |format|
      format.html { redirect_to advertiser_notifications_path, notice: 'Notification marked as read.' }
      format.json { render json: { success: true, unread_count: current_user.notifications.unread.count } }
      format.turbo_stream
    end
  end

  # POST /advertiser/notifications/mark_all_read
  def mark_all_read
    current_user.notifications.unread.update_all(read: true)
    
    respond_to do |format|
      format.html { redirect_to advertiser_notifications_path, notice: 'All notifications marked as read.' }
      format.json { render json: { success: true, unread_count: 0 } }
      format.turbo_stream
    end
  end

  # DELETE /advertiser/notifications/:id
  def destroy
    @notification.destroy
    
    respond_to do |format|
      format.html { redirect_to advertiser_notifications_path, notice: 'Notification deleted.' }
      format.json { render json: { success: true } }
      format.turbo_stream
    end
  end

  # DELETE /advertiser/notifications/clear_all
  def clear_all
    current_user.notifications.where(read: true).delete_all
    
    respond_to do |format|
      format.html { redirect_to advertiser_notifications_path, notice: 'All read notifications cleared.' }
      format.json { render json: { success: true } }
    end
  end

  # GET /advertiser/notifications/unread_count
  def unread_count
    render json: { count: current_user.notifications.unread.count }
  end

  # GET /advertiser/notifications/recent
  def recent
    @notifications = current_user.notifications
                                  .for_advertiser
                                  .or(current_user.notifications.where(notification_type: 'system'))
                                  .recent_unread
                                  .limit(5)

    render partial: 'advertiser/shared/notification_items', locals: { notifications: @notifications }
  end

  private

  def set_notification
    @notification = current_user.notifications.find(params[:id])
  end

  def require_advertiser!
    unless current_user&.advertiser?
      redirect_to root_path, alert: 'Access denied.'
    end
  end

  def notifications_json
    @notifications.map { |n| notification_json(n) }
  end

  def notification_json(notification)
    {
      id: notification.id,
      title: notification.title,
      message: notification.message,
      type: notification.notification_type,
      priority: notification.priority,
      read: notification.read,
      link: notification.link,
      icon_svg: notification.icon_svg,
      color: notification.color,
      bg_class: notification.bg_class,
      text_class: notification.text_class,
      time_ago: notification.time_ago,
      created_at: notification.created_at
    }
  end
end