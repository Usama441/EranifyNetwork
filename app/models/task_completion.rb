class TaskCompletion < ApplicationRecord
  # Include concerns
  include Pointable

  # Associations
  belongs_to :user
  belongs_to :task
  belongs_to :reviewer, class_name: 'User', optional: true
  
  # Auto Verification Associations
  belongs_to :verification_token, class_name: 'TaskVerificationToken', optional: true
  belongs_to :video_session, class_name: 'VideoWatchSession', optional: true
  belongs_to :install_event, class_name: 'AndroidInstallEvent', optional: true
  belongs_to :instagram_verification, class_name: 'InstagramVerification', optional: true

  # Enums
  enum :status, { pending: 'pending', approved: 'approved', rejected: 'rejected' }

  # Validations
  validates :user_id, uniqueness: { scope: :task_id, message: 'has already completed this task' }

  # Scopes
  scope :recent, -> { order(completed_at: :desc) }
  scope :for_user, ->(user) { where(user: user) }
  scope :pending_review, -> { pending }
  scope :approved_today, -> { approved.where('reviewed_at >= ?', Time.current.beginning_of_day) }
  scope :auto_verified, -> { where.not(auto_verified_at: nil) }
  scope :by_verification_method, ->(method) { where(verification_method: method) if method.present? }

  # Callbacks
  after_create :broadcast_dashboard_update
  after_update :award_points_on_approval
  after_update :broadcast_dashboard_update, if: :saved_change_to_status?

  # Approve task completion
  def approve!(reviewer:, points: nil)
    return unless pending?

    self.reviewer = reviewer
    self.status = 'approved'
    self.reviewed_at = Time.current
    self.points_awarded = points || task.reward_points
    self.amount_awarded = points_to_amount(points_awarded)
    save!
  end

  # Reject task completion
  def reject!(reviewer:, reason: nil)
    return unless pending?

    self.reviewer = reviewer
    self.status = 'rejected'
    self.reviewed_at = Time.current
    self.rejection_reason = reason
    save!
  end

  # Time ago
  def time_ago
    return 'Never' unless completed_at
    ApplicationController.helpers.time_ago_in_words(completed_at) + ' ago'
  end

  # Status badge class
  def status_badge_class
    case status
    when 'pending' then 'status-pending'
    when 'approved' then 'status-approved'
    when 'rejected' then 'status-rejected'
    end
  end

  # ============ AUTO VERIFICATION METHODS ============

  # Check if this was auto verified
  def auto_verified?
    auto_verified_at.present?
  end

  # Auto approve for auto-verifiable tasks
  def auto_approve!
    return unless pending?
    return unless task&.auto_verifiable?

    self.status = 'approved'
    self.auto_verified_at = Time.current
    self.reviewed_at = Time.current
    self.points_awarded ||= task.reward_points
    self.amount_awarded ||= points_to_amount(points_awarded)
    save!
  end

  # Verification method display
  def verification_method_display
    return 'Manual Review' unless verification_method.present?

    case verification_method
    when 'auto_video' then 'Auto - Video Watch'
    when 'android_install' then 'Auto - App Install'
    when 'website_click' then 'Auto - Click Tracking'
    when 'auto_instagram_follow' then 'Auto - Instagram Follow'
    else verification_method.humanize
    end
  end

  private

  def award_points_on_approval
    return unless saved_change_to_status? && status == 'approved'

    # Add to user's wallet
    user.wallet.credit!(
      amount_awarded,
      transaction_type: 'earning',
      reference: self,
      description: "Task completed: #{task.title}"
    )

    # Update user's streak
    user.streak&.update_streak!

    # Process referral bonus (if applicable)
    ReferralBonusJob.perform_later(user.id, points_awarded) if user.referrer.present?
  end

  def broadcast_dashboard_update
    # Notify the advertiser who owns the task
    return unless task&.advertiser

    # Clear dashboard cache
    Advertiser::DashboardDataService.clear_cache(task.advertiser.id)
    
    # Broadcast stats update
    AdvertiserDashboardBroadcastJob.perform_later(
      task.advertiser.id, 
      :stats
    )
    
    # Broadcast tasks update
    AdvertiserDashboardBroadcastJob.perform_later(
      task.advertiser.id,
      :tasks
    )
    
    # Broadcast pending approvals update if status changed
    if saved_change_to_status? || status == 'pending'
      AdvertiserDashboardBroadcastJob.perform_later(
        task.advertiser.id,
        :pending_approvals
      )
    end
  end
end
