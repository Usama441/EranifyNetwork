class UserStreak < ApplicationRecord
  belongs_to :user

  # Validations
  validates :user_id, uniqueness: true

  # Update streak when user completes a task
  def update_streak!
    today = Date.current

    if last_activity_date == today
      # Already updated today
      return
    elsif last_activity_date == yesterday
      # Consecutive day
      self.current_streak += 1
      self.current_streak = 1 if current_streak.zero?
    elsif last_activity_date && last_activity_date < yesterday
      # Streak broken
      self.current_streak = 1
    else
      # First activity
      self.current_streak = 1
    end

    self.last_activity_date = today
    self.longest_streak = [longest_streak, current_streak].max
    update_week_data!(today)
    update_bonus_percentage!
    save!
  end

  # Get week data for display
  def week_display
    today = Date.current
    start_of_week = today.beginning_of_week(:monday)

    (0..6).map do |day_offset|
      date = start_of_week + day_offset.days
      day_name = date.strftime('%a').downcase.first(3)
      {
        day: day_name,
        completed: week_data[day_name] == true || week_data[date.to_s] == true,
        date: date
      }
    end
  end

  # Calculate bonus percentage based on streak
  def current_bonus_percentage
    thresholds = SystemSetting.streak_bonus_thresholds
    bonus = 0
    thresholds.each do |days, percentage|
      bonus = percentage if current_streak >= days.to_i
    end
    bonus
  end

  # Check if streak is active (within last 24 hours)
  def active?
    last_activity_date && last_activity_date >= yesterday
  end

  # Days until next milestone
  def days_to_next_milestone
    thresholds = SystemSetting.streak_bonus_thresholds.keys.map(&:to_i).sort
    next_milestone = thresholds.find { |t| t > current_streak }
    return nil unless next_milestone
    next_milestone - current_streak
  end

  private

  def yesterday
    Date.current - 1.day
  end

  def update_week_data!(date)
    # Reset week data if it's a new week
    week_start = date.beginning_of_week(:monday)
    if week_data['week_start'].blank? || Date.parse(week_data['week_start']) < week_start
      self.week_data = { 'week_start' => week_start.to_s }
    end

    # Mark today as completed
    day_name = date.strftime('%a').downcase.first(3)
    self.week_data[day_name] = true
    self.week_data[date.to_s] = true
  end

  def update_bonus_percentage!
    self.current_bonus_percentage = current_bonus_percentage
  end
end
