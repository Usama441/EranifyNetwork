# Advertiser Dashboard Channel
# Provides real-time updates for advertiser dashboard via Action Cable

class AdvertiserDashboardChannel < ApplicationCable::Channel
  def subscribed
    if current_user.present?
      # Stream for this specific user (for direct messages)
      stream_for current_user
      
      # Also stream from specific dashboard sections
      stream_from "advertiser_dashboard:#{current_user.id}:stats"
      stream_from "advertiser_dashboard:#{current_user.id}:budget"
      stream_from "advertiser_dashboard:#{current_user.id}:tasks"
      stream_from "advertiser_dashboard:#{current_user.id}:campaigns"
      stream_from "advertiser_dashboard:#{current_user.id}:reports"
      stream_from "advertiser_dashboard:#{current_user.id}:audience"
      
      logger.info "AdvertiserDashboardChannel: User #{current_user.id} subscribed to all streams"
      
      # Send confirmation
      transmit({ type: 'connection_established', user_id: current_user.id })
    else
      logger.info "AdvertiserDashboardChannel: No user, rejecting"
      reject
    end
  end

  def unsubscribed
    stop_all_streams
    logger.info "AdvertiserDashboardChannel: Unsubscribed"
  end

  # Handle incoming data from client
  def receive(data)
    logger.info "AdvertiserDashboardChannel: Received #{data}"
  end
end