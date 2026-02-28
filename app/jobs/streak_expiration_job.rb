class StreakExpirationJob < ApplicationJob
  queue_as :default

  def perform
    Rails.logger.info "Starting streak expiration job..."
    
    # Reset streaks for users who haven't been active today
    expired_streaks = UserStreak.where('last_activity_date < ?', Date.current - 1.day)
                                 .where.not(current_streak: 0)
    
    count = expired_streaks.count
    
    expired_streaks.find_each do |streak|
      streak.update!(current_streak: 0)
    end
    
    Rails.logger.info "Streak expiration job completed. Reset #{count} streaks."
    count
  end
end