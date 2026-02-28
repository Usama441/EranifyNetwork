class StreakCalculationJob < ApplicationJob
  queue_as :low

  def perform
    # Reset streaks for users who haven't been active today
    UserStreak.where.not(last_activity_date: [Date.current, Date.current - 1.day])
              .find_each do |streak|
      streak.update!(current_streak: 0)
    end

    # Check for weekly streak bonuses
    check_weekly_bonuses
  end

  private

  def check_weekly_bonuses
    # Award streak bonuses for users who completed all 7 days
    UserStreak.where('current_streak >= ?', 7)
              .where(bonus_awarded_this_week: false)
              .find_each do |streak|
      award_streak_bonus(streak)
    end
  end

  def award_streak_bonus(streak)
    bonus_percentage = streak.current_bonus_percentage
    return if bonus_percentage <= 0

    bonus_amount = calculate_bonus_amount(streak.user, bonus_percentage)
    streak.user.wallet.credit!(
      bonus_amount,
      transaction_type: 'streak_bonus',
      description: "Streak bonus for #{streak.current_streak} days"
    )
    streak.update!(bonus_awarded_this_week: true)
  end

  def calculate_bonus_amount(user, percentage)
    total_earned = user.wallet.total_earned
    (total_earned * percentage / 100).round(2)
  end
end