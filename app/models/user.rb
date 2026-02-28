class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # Fix for Devise + Rails 8 compatibility issue with serialize_from_session
  def self.serialize_from_session(key, salt = nil)
    # Rails 8 compatibility: handle both single and two-argument calls
    if salt.nil?
      # Called with just the key (Rails 8+)
      find_by(id: key)
    else
      # Called with both key and salt (older versions)
      find_by(id: key)
    end
  end

  # Include concerns
  include Pointable
  include SoftDeletable

  # Enum for roles
  enum :role, { earner: 0, advertiser: 1, admin: 2 }, default: :earner

  # Validations
  validates :first_name, presence: { message: "First name is required" }
  validates :last_name, presence: { message: "Last name is required" }
  validates :phone, presence: { message: "Phone number is required" },
                    format: { with: /\A[\d\s\-\+\(\)]+\z/, message: "Please enter a valid phone number" },
                    length: { minimum: 10, maximum: 15, message: "Phone number must be between 10-15 digits" }

  # Custom validation to prevent duplicate email registration
  validate :check_email_uniqueness_on_create, on: :create

  # Callbacks
  before_create :generate_referral_code
  after_create :create_wallet!, :create_streak!

  # Associations - Wallet
  has_one :wallet, dependent: :destroy
  
  # Associations - KYC
  has_one :kyc, dependent: :destroy

  # Associations - Streak
  has_one :streak, class_name: 'UserStreak', dependent: :destroy

  # Associations - Task Completions (as earner)
  has_many :task_completions, dependent: :destroy
  has_many :completed_tasks, through: :task_completions, source: :task

  # Associations - Tasks (as advertiser)
  has_many :tasks, foreign_key: 'advertiser_id', dependent: :nullify

  # Associations - Withdrawals
  has_many :withdrawals, dependent: :destroy

  # Associations - Referrals (as referrer)
  has_many :referrals_made, class_name: 'Referral', foreign_key: 'referrer_id', dependent: :destroy
  has_many :referees, through: :referrals_made, source: :referee

  # Associations - Referrals (as referee)
  belongs_to :referrer, class_name: 'User', foreign_key: 'referred_by_id', optional: true
  has_one :referral_as_referee, class_name: 'Referral', foreign_key: 'referee_id', dependent: :nullify

  # Associations - Task Reviews (as admin/reviewer)
  has_many :reviewed_completions, class_name: 'TaskCompletion', foreign_key: 'reviewer_id'

  # Associations - Processed Withdrawals (as admin)
  has_many :processed_withdrawals, class_name: 'Withdrawal', foreign_key: 'processed_by_id'

  # Associations - Notifications
  has_many :notifications, dependent: :destroy

  # Associations - Campaign Drafts
  has_many :campaign_drafts, dependent: :destroy

  # Associations - Settings
  has_one :preference, class_name: 'UserPreference', dependent: :destroy
  has_many :user_sessions, dependent: :destroy
  has_many :social_accounts, dependent: :destroy

  # ActiveStorage
  has_one_attached :avatar

  # Check if user is verified
  def verified?
    verified_at.present?
  end

  # Wallet balance
  def balance
    wallet&.balance || 0
  end

  # Available balance for withdrawal
  def available_balance
    wallet&.balance || 0
  end

  # Pending balance from pending tasks
  def pending_balance
    wallet&.pending_balance || 0
  end

  # Total points earned
  def total_points
    wallet&.total_points || 0
  end

  # Referral code
  def generate_referral_code
    self.referral_code ||= loop do
      code = "EAR#{SecureRandom.hex(4).upcase}"
      break code unless User.exists?(referral_code: code)
    end
  end

  # Referral link
  def referral_link
    "#{Rails.application.config.action_mailer.default_url_options[:host]}/register?ref=#{referral_code}"
  end

  # Stats methods
  def tasks_completed_today
    task_completions.where(status: 'approved')
                    .where('completed_at >= ?', Time.current.beginning_of_day)
                    .count
  end

  def points_earned_today
    task_completions.where(status: 'approved')
                    .where('completed_at >= ?', Time.current.beginning_of_day)
                    .sum(:points_awarded)
  end

  def pending_task_count
    task_completions.where(status: 'pending').count
  end

  def approved_task_count
    task_completions.where(status: 'approved').count
  end

  def rejected_task_count
    task_completions.where(status: 'rejected').count
  end

  # Referral stats
  def total_referrals
    referrals_made.count
  end

  def active_referrals
    referrals_made.where(status: 'active').count
  end

  def referral_earnings
    wallet&.total_referral_earned || 0
  end

  # Full name
  def full_name
    "#{first_name} #{last_name}".strip
  end

  # Display name (truncated)
  def display_name
    full_name.truncate(20)
  end

  # ========== KYC METHODS ==========
  
  # Check if user has KYC record
  def has_kyc?
    kyc.present?
  end
  
  # Check if KYC is approved
  def kyc_approved?
    kyc&.approved? || false
  end
  
  # Check if KYC is pending
  def kyc_pending?
    kyc&.pending_review? || false
  end
  
  # Check if KYC is rejected
  def kyc_rejected?
    kyc&.rejected? || false
  end
  
  # Check if user can make withdrawal (KYC required)
  def can_withdraw?
    kyc_approved? && balance >= SystemSetting.minimum_withdrawal_amount
  end
  
  # KYC status for display
  def kyc_status
    return 'not_submitted' unless has_kyc?
    kyc.status
  end

  # ========== FRAUD PREVENTION METHODS ==========

  # Check if user is flagged for fraud
  def fraud_flagged?
    fraud_flagged == true
  end

  # Flag user for fraud
  def flag_for_fraud!(reason:)
    update!(
      fraud_flagged: true,
      fraud_reason: reason,
      fraud_flagged_at: Time.current
    )

    # Optionally suspend wallet
    wallet&.freeze! if wallet.present?
  end

  # Unflag user
  def unflag_fraud!
    update!(
      fraud_flagged: false,
      fraud_reason: nil,
      fraud_flagged_at: nil
    )
  end

  # Update risk score
  def update_risk_score!(points)
    new_score = [risk_score + points, 100].min
    update!(risk_score: new_score)
  end

  # Check if user can perform verification
  def can_verify_tasks?
    return false if fraud_flagged?
    return false if risk_score > 80
    true
  end

  # Risk level based on score
  def risk_level
    case risk_score
    when 0..20 then 'low'
    when 21..50 then 'medium'
    when 51..80 then 'high'
    else 'critical'
    end
  end

  # Recent verification activity
  def recent_verification_activity
    task_completions.where('created_at > ?', 24.hours.ago).count
  end

  # Check for suspicious activity
  def suspicious_activity?
    return true if fraud_flagged?
    return true if risk_score > 70
    return true if recent_verification_activity > 50
    false
  end

  private

  def check_email_uniqueness_on_create
    if User.where(email: email).exists?
      errors.add(:email, "is already registered. Please sign in or use a different email.")
    end
  end

  def create_wallet!
    Wallet.create!(user: self) unless wallet.present?
  end

  def create_streak!
    UserStreak.create!(user: self) unless streak.present?
  end
end
