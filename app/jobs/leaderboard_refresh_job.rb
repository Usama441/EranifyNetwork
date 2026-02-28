class LeaderboardRefreshJob < ApplicationJob
  queue_as :default

  def perform
    Rails.logger.info "Starting leaderboard refresh job..."
    
    # Clear all leaderboard caches
    Rails.cache.delete_matched('leaderboard_*')
    
    # Pre-cache top earners
    cache_leaderboard('all_time', User.joins(:wallet)
                                       .where(role: 'earner')
                                       .where.not(wallets: { total_earned: nil })
                                       .select('users.*, wallets.total_earned as total_earnings')
                                       .order('total_earnings DESC')
                                       .limit(10))
    
    # Cache this week's top earners
    cache_leaderboard('weekly', User.joins(:wallet, :task_completions)
                                    .where(role: 'earner')
                                    .where(task_completions: { status: 'approved' })
                                    .where('task_completions.reviewed_at >= ?', 1.week.ago)
                                    .select('users.*, SUM(task_completions.amount_awarded) as weekly_earnings')
                                    .group('users.id')
                                    .order('weekly_earnings DESC')
                                    .limit(10))
    
    Rails.logger.info "Leaderboard refresh job completed."
    true
  end

  private

  def cache_leaderboard(period, users)
    Rails.cache.fetch("leaderboard_#{period}", expires_in: 15.minutes) do
      users.map do |user|
        {
          id: user.id,
          name: user.display_name,
          earned: (user.respond_to?(:total_earnings) ? user.total_earnings : user.weekly_earnings) || 0,
          avatar: user.full_name.split.map(&:first).join.upcase[0..1]
        }
      end
    end
  end
end