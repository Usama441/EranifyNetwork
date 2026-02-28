class LowBalanceCheckJob < ApplicationJob
  queue_as :default

  # Threshold for low balance warning (in PKR)
  LOW_BALANCE_THRESHOLD = 500

  def perform
    # Get all advertisers with advertiser role
    advertisers = User.where(role: 'advertiser')
    
    advertisers.find_each do |advertiser|
      check_and_notify(advertiser)
    end
  end

  private

  def check_and_notify(advertiser)
    # Get current balance (assuming user has a wallet or balance attribute)
    balance = get_advertiser_balance(advertiser)
    
    return if balance.nil?
    
    # Check if balance is below threshold
    if balance < LOW_BALANCE_THRESHOLD
      # Check if we already sent a notification recently (within 24 hours)
      return if recent_low_balance_notification?(advertiser)
      
      # Create low balance notification
      Notification.create_low_balance_notification(advertiser, balance)
      
      Rails.logger.info "Low balance notification sent to advertiser #{advertiser.id} (Balance: Rs. #{balance})"
    end
  end

  def get_advertiser_balance(advertiser)
    # This depends on your wallet/balance implementation
    # Adjust based on your actual data model
    
    # Option 1: If user has a balance column
    # return advertiser.balance if advertiser.respond_to?(:balance)
    
    # Option 2: If user has a wallet association
    # return advertiser.wallet&.balance
    
    # Option 3: Calculate from transactions
    # Calculate total deposits minus total spent on tasks/campaigns
    
    # For now, return nil if no balance method available
    # This should be replaced with actual balance logic
    nil
  end

  def recent_low_balance_notification?(advertiser)
    # Check if a low balance notification was sent in the last 24 hours
    advertiser.notifications
               .where(notification_type: 'budget')
               .where('title LIKE ?', '%Low Balance%')
               .where('created_at > ?', 24.hours.ago)
               .exists?
  end
end