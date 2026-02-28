class Notification < ApplicationRecord
  # Associations
  belongs_to :user

  # Enums for notification types (supports both earner and advertiser)
  enum :notification_type, {
    # Earner types
    earning: 'earning',
    withdrawal: 'withdrawal',
    referral: 'referral',
    kyc: 'kyc',
    task: 'task',
    bonus: 'bonus',
    security: 'security',
    streak: 'streak',
    # Advertiser types
    campaign: 'campaign',
    budget: 'budget',
    deposit: 'deposit',
    performance: 'performance',
    support: 'support',
    # System type
    system: 'system'
  }

  # Priority levels
  enum :priority, { low: 0, medium: 1, high: 2 }

  # Scopes
  scope :unread, -> { where(read: false) }
  scope :read, -> { where(read: true) }
  scope :recent, -> { order(created_at: :desc) }
  scope :by_type, ->(type) { where(notification_type: type) if type.present? }
  scope :for_earner, -> { where(notification_type: %w[earning withdrawal referral kyc task bonus security streak]) }
  scope :for_advertiser, -> { where(notification_type: %w[campaign budget deposit performance support]) }
  scope :high_priority, -> { where(priority: :high) }
  scope :recent_unread, -> { unread.recent }

  # Validations
  validates :title, presence: true
  validates :notification_type, presence: true
  validates :priority, presence: true

  # Callbacks
  after_create :broadcast_notification

  # Mark as read
  def mark_as_read!
    update!(read: true)
  end

  # Mark as unread
  def mark_as_unread!
    update!(read: false)
  end

  # Time ago in words
  def time_ago
    ApplicationController.helpers.time_ago_in_words(created_at) + ' ago'
  end

  # Check if notification is for earner
  def earner_notification?
    %w[earning withdrawal referral kyc task bonus security streak].include?(notification_type)
  end

  # Check if notification is for advertiser
  def advertiser_notification?
    %w[campaign budget deposit performance support].include?(notification_type)
  end

  # Icon based on notification type
  def icon_name
    case notification_type
    when 'earning' then 'currency-dollar'
    when 'withdrawal' then 'cash'
    when 'referral' then 'users'
    when 'kyc' then 'check-badge'
    when 'task' then 'clipboard-check'
    when 'bonus' then 'gift'
    when 'security' then 'shield-check'
    when 'streak' then 'fire'
    when 'campaign' then 'megaphone'
    when 'budget' then 'chart-pie'
    when 'deposit' then 'credit-card'
    when 'performance' then 'chart-bar'
    when 'support' then 'chat-bubble-left'
    else 'bell'
    end
  end

  # SVG icon based on notification type
  def icon_svg
    case notification_type
    when 'earning', 'deposit'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg>'
    when 'withdrawal'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 2v20M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg>'
    when 'referral'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>'
    when 'kyc'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"/><polyline points="22 4 12 14.01 9 11.01"/></svg>'
    when 'task'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg>'
    when 'bonus'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M20 12v10H4V12M2 7h20v5H2zM12 22V7M12 7H7.5a2.5 2.5 0 0 1 0-5C11 2 12 7 12 7zM12 7h4.5a2.5 2.5 0 0 0 0-5C13 2 12 7 12 7z"/></svg>'
    when 'security'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/></svg>'
    when 'streak'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M13 2L3 14h9l-1 8 10-12h-9l1-8z"/></svg>'
    when 'campaign'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 11h18M5 11V6a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v5M5 11v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-7"/><circle cx="12" cy="15" r="2"/></svg>'
    when 'budget'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21.21 15.89A10 10 0 1 1 8 2.83"/><path d="M22 12A10 10 0 0 0 12 2v10z"/></svg>'
    when 'performance'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M18 20V10M12 20V4M6 20v-6"/></svg>'
    when 'support'
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/></svg>'
    else
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>'
    end
  end

  # Color based on notification type
  def color
    case notification_type
    when 'earning' then '#34d399'      # Green
    when 'withdrawal' then '#fbbf24'   # Yellow
    when 'referral' then '#8b5cf6'     # Purple
    when 'kyc' then '#3b82f6'          # Blue
    when 'task' then '#06b6d4'         # Cyan
    when 'bonus' then '#f97316'        # Orange
    when 'security' then '#ef4444'     # Red
    when 'streak' then '#f97316'       # Orange
    when 'campaign' then '#3b82f6'     # Blue
    when 'budget' then '#fbbf24'       # Yellow
    when 'deposit' then '#34d399'      # Green
    when 'performance' then '#8b5cf6'  # Purple
    when 'support' then '#06b6d4'      # Cyan
    else '#6b7280'                     # Gray
    end
  end

  # Background color class based on notification type
  def bg_class
    case notification_type
    when 'earning', 'deposit' then 'bg-success/10'
    when 'withdrawal', 'budget' then 'bg-warning/10'
    when 'referral', 'performance' then 'bg-accent/10'
    when 'kyc', 'campaign' then 'bg-primary/10'
    when 'task', 'support' then 'bg-info/10'
    when 'bonus', 'streak' then 'bg-orange-500/10'
    when 'security' then 'bg-danger/10'
    else 'bg-gray-500/10'
    end
  end

  # Text color class based on notification type
  def text_class
    case notification_type
    when 'earning', 'deposit' then 'text-success'
    when 'withdrawal', 'budget' then 'text-warning'
    when 'referral', 'performance' then 'text-accent'
    when 'kyc', 'campaign' then 'text-primary'
    when 'task', 'support' then 'text-info'
    when 'bonus', 'streak' then 'text-orange-500'
    when 'security' then 'text-danger'
    else 'text-gray-500'
    end
  end

  # Broadcast notification to user
  def broadcast_notification
    NotificationBroadcastJob.perform_later(self)
  end

  # Class methods
  class << self
    # =====================
    # EARNER NOTIFICATIONS
    # =====================

    # Create earning notification
    def create_earning_notification(user, amount, task_title)
      create!(
        user: user,
        title: 'Task Completed!',
        message: "You earned Rs. #{amount} for completing: #{task_title}",
        notification_type: 'earning',
        priority: :medium,
        link: '/earner/my_tasks'
      )
    end

    # Create task approved notification
    def create_task_approved_notification(user, task_title, amount)
      create!(
        user: user,
        title: 'Task Approved!',
        message: "Your task '#{task_title}' has been approved. +Rs. #{amount} earned!",
        notification_type: 'task',
        priority: :high,
        link: '/earner/my_tasks'
      )
    end

    # Create task rejected notification
    def create_task_rejected_notification(user, task_title, reason = nil)
      message = "Your task '#{task_title}' was rejected."
      message += " Reason: #{reason}" if reason.present?
      
      create!(
        user: user,
        title: 'Task Rejected',
        message: message,
        notification_type: 'task',
        priority: :high,
        link: '/earner/my_tasks'
      )
    end

    # Create new tasks notification
    def create_new_tasks_notification(user, count)
      create!(
        user: user,
        title: 'New Tasks Available',
        message: "#{count} new tasks matching your profile are now available!",
        notification_type: 'task',
        priority: :medium,
        link: '/earner/tasks'
      )
    end

    # Create withdrawal notification
    def create_withdrawal_notification(user, amount, status)
      status_text = status == 'completed' ? 'processed' : status
      
      title = case status
              when 'pending' then 'Withdrawal Requested'
              when 'completed' then 'Withdrawal Processed'
              when 'failed' then 'Withdrawal Failed'
              else "Withdrawal #{status_text.titleize}"
              end
      
      message = case status
                when 'pending' then "Your withdrawal request for Rs. #{amount} has been submitted."
                when 'completed' then "Your withdrawal of Rs. #{amount} has been sent to your payment method."
                when 'failed' then "Your withdrawal of Rs. #{amount} has failed. Please try again."
                else "Your withdrawal of Rs. #{amount} has been #{status_text}."
                end

      create!(
        user: user,
        title: title,
        message: message,
        notification_type: 'withdrawal',
        priority: status == 'failed' ? :high : :medium,
        link: '/earner/wallet'
      )
    end

    # Create referral notification
    def create_referral_notification(user, referee_name, bonus = nil)
      message = "#{referee_name} joined using your referral link!"
      message += " You earned Rs. #{bonus}!" if bonus.present?

      create!(
        user: user,
        title: 'New Referral!',
        message: message,
        notification_type: 'referral',
        priority: :medium,
        link: '/earner/referrals'
      )
    end

    # Create KYC notification
    def create_kyc_notification(user, status, reason = nil)
      message = case status
                when 'approved' then 'Your KYC verification has been approved!'
                when 'rejected' then "Your KYC was rejected.#{reason.present? ? " Reason: #{reason}" : ''}"
                when 'pending' then 'Your KYC documents are under review.'
                else 'KYC status updated.'
                end

      create!(
        user: user,
        title: 'KYC Update',
        message: message,
        notification_type: 'kyc',
        priority: :high,
        link: '/earner/kyc'
      )
    end

    # Create bonus notification
    def create_bonus_notification(user, amount, reason)
      create!(
        user: user,
        title: 'Bonus Earned!',
        message: "You received Rs. #{amount} - #{reason}",
        notification_type: 'bonus',
        priority: :medium
      )
    end

    # Create streak milestone notification
    def create_streak_milestone_notification(user, days)
      create!(
        user: user,
        title: 'Streak Milestone!',
        message: "Amazing! You've maintained a #{days}-day streak! Keep it going!",
        notification_type: 'streak',
        priority: :low,
        link: '/earner/dashboard'
      )
    end

    # Create streak at risk notification
    def create_streak_at_risk_notification(user, days)
      create!(
        user: user,
        title: 'Streak at Risk!',
        message: "Your #{days}-day streak is at risk! Complete a task today to keep it going.",
        notification_type: 'streak',
        priority: :medium,
        link: '/earner/tasks'
      )
    end

    # Create security alert notification
    def create_security_alert_notification(user, message, device_info = nil)
      create!(
        user: user,
        title: 'Security Alert',
        message: message,
        notification_type: 'security',
        priority: :high,
        data: { device_info: device_info }
      )
    end

    # =========================
    # ADVERTISER NOTIFICATIONS
    # =========================

    # Create campaign approved notification
    def create_campaign_approved_notification(user, campaign_name)
      create!(
        user: user,
        title: 'Campaign Approved',
        message: "Your campaign '#{campaign_name}' has been approved and is now live!",
        notification_type: 'campaign',
        priority: :high,
        link: '/advertiser/campaigns'
      )
    end

    # Create campaign rejected notification
    def create_campaign_rejected_notification(user, campaign_name, reason = nil)
      message = "Your campaign '#{campaign_name}' was rejected."
      message += " Reason: #{reason}" if reason.present?

      create!(
        user: user,
        title: 'Campaign Rejected',
        message: message,
        notification_type: 'campaign',
        priority: :high,
        link: '/advertiser/campaigns'
      )
    end

    # Create campaign paused notification
    def create_campaign_paused_notification(user, campaign_name, reason = nil)
      message = "Your campaign '#{campaign_name}' has been paused."
      message += " #{reason}" if reason.present?

      create!(
        user: user,
        title: 'Campaign Paused',
        message: message,
        notification_type: 'campaign',
        priority: :high,
        link: '/advertiser/campaigns'
      )
    end

    # Create campaign completed notification
    def create_campaign_completed_notification(user, campaign_name)
      create!(
        user: user,
        title: 'Campaign Completed',
        message: "Your campaign '#{campaign_name}' has completed its run.",
        notification_type: 'campaign',
        priority: :medium,
        link: '/advertiser/campaigns'
      )
    end

    # Create low balance notification
    def create_low_balance_notification(user, current_balance)
      create!(
        user: user,
        title: 'Low Balance Warning',
        message: "Your balance is running low (Rs. #{current_balance}). Add funds to continue running campaigns.",
        notification_type: 'budget',
        priority: :high,
        link: '/advertiser/finance/deposit'
      )
    end

    # Create deposit success notification
    def create_deposit_success_notification(user, amount)
      create!(
        user: user,
        title: 'Deposit Successful',
        message: "Your deposit of Rs. #{amount} has been credited to your account.",
        notification_type: 'deposit',
        priority: :medium,
        link: '/advertiser/finance/budget'
      )
    end

    # Create deposit failed notification
    def create_deposit_failed_notification(user, amount, reason = nil)
      message = "Your deposit of Rs. #{amount} has failed."
      message += " #{reason}" if reason.present?

      create!(
        user: user,
        title: 'Deposit Failed',
        message: message,
        notification_type: 'deposit',
        priority: :high,
        link: '/advertiser/finance/deposit'
      )
    end

    # Create task completed notification (for advertiser)
    def create_advertiser_task_completed_notification(user, task_title, completions_count)
      create!(
        user: user,
        title: 'Task Completions',
        message: "#{completions_count} users completed your task '#{task_title}'.",
        notification_type: 'task',
        priority: :medium,
        link: '/advertiser/tasks'
      )
    end

    # Create task milestone notification
    def create_task_milestone_notification(user, task_title, percentage)
      create!(
        user: user,
        title: 'Task Milestone',
        message: "Your task '#{task_title}' has reached #{percentage}% completion!",
        notification_type: 'performance',
        priority: :low,
        link: '/advertiser/tasks'
      )
    end

    # Create weekly report notification
    def create_weekly_report_notification(user)
      create!(
        user: user,
        title: 'Weekly Report Ready',
        message: 'Your weekly performance report is now available.',
        notification_type: 'performance',
        priority: :low,
        link: '/advertiser/analytics/reports'
      )
    end

    # Create support reply notification
    def create_support_reply_notification(user, ticket_id)
      create!(
        user: user,
        title: 'Support Update',
        message: "You have a new reply on your support ticket ##{ticket_id}.",
        notification_type: 'support',
        priority: :medium,
        link: '/advertiser/support'
      )
    end

    # =====================
    # SYSTEM NOTIFICATIONS
    # =====================

    # Create system notification
    def create_system_notification(user, title, message, link = nil)
      create!(
        user: user,
        title: title,
        message: message,
        notification_type: 'system',
        priority: :medium,
        link: link
      )
    end

    # Broadcast system notification to all users
    def broadcast_system_notification(title, message, link = nil, user_scope = nil)
      users = user_scope || User.all
      users.find_each do |user|
        create_system_notification(user, title, message, link)
      end
    end

    # =====================
    # UTILITY METHODS
    # =====================

    # Mark all as read for user
    def mark_all_read_for(user)
      where(user: user, read: false).update_all(read: true)
    end

    # Unread count for user
    def unread_count_for(user)
      where(user: user, read: false).count
    end

    # Clear old read notifications (older than 30 days)
    def clear_old_read_notifications(days = 30)
      where(read: true).where('created_at < ?', days.days.ago).delete_all
    end
  end
end