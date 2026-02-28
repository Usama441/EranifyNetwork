class KycReminderJob < ApplicationJob
  queue_as :default

  def perform
    Rails.logger.info "Starting KYC reminder job..."
    
    # Find users without KYC who registered 3+ days ago
    users_without_kyc = User.where.missing(:kyc)
                            .where('created_at < ?', 3.days.ago)
                            .where(role: 'earner')
    
    count = 0
    users_without_kyc.find_each do |user|
      # Only send reminder if they haven't received one recently
      # You could track this with a sent_at field if needed
      KycMailer.reminder(user).deliver_later
      count += 1
    end
    
    # Also remind users with incomplete/draft KYC
    incomplete_kyc = Kyc.where(status: 'not_submitted')
                        .where('created_at < ?', 2.days.ago)
    
    incomplete_kyc.find_each do |kyc|
      KycMailer.incomplete_reminder(kyc.user).deliver_later
      count += 1
    end
    
    Rails.logger.info "KYC reminder job completed. Sent #{count} reminders."
    count
  end
end