class InstagramVerification < ApplicationRecord
  # Constants
  STATUSES = %w[pending processing completed failed].freeze
  REVIEW_STATUSES = %w[pending approved rejected].freeze
  
  # Associations
  belongs_to :task_completion
  belongs_to :reviewer, class_name: 'User', optional: true
  has_one_attached :screenshot
  
  # Delegates
  delegate :user, :task, to: :task_completion, allow_nil: true
  
  # User's Instagram username (extracted from screenshot or fallback)
  def instagram_username
    extracted_username.presence || task_completion&.user&.username
  end
  
  # Target Instagram username for this verification
  def target_username
    task&.target_instagram_username
  end
  
  # Validations
  validates :status, inclusion: { in: STATUSES }
  validates :review_status, inclusion: { in: REVIEW_STATUSES }
  validates :task_completion_id, uniqueness: true
  validates :auto_approve_at, presence: true
  validates :screenshot, presence: true, on: :create
  
  # Callbacks
  before_create :set_filename
  before_validation :set_auto_approve_time, on: :create
  
  # Scopes
  scope :pending_review, -> { where(review_status: 'pending') }
  scope :approved, -> { where(review_status: 'approved') }
  scope :rejected, -> { where(review_status: 'rejected') }
  scope :verified, -> { where(review_status: 'approved') }
  scope :failed, -> { where(status: 'failed') }
  scope :auto_approve_eligible, -> { where(review_status: 'pending').where('auto_approve_at <= ?', Time.current) }
  scope :with_high_confidence, -> { where('confidence_score >= ?', 0.85) }
  
  # State machine methods for status
  def pending?; status == 'pending'; end
  def processing?; status == 'processing'; end
  def completed?; status == 'completed'; end
  def failed?; status == 'failed'; end
  
  def start_processing!
    update!(status: 'processing')
  end
  
  def complete!(results)
    update!(
      status: 'completed',
      full_screen: results['full_screen'],
      timestamp_match: results['timestamp_match'],
      following_detected: results['following_detected'],
      username_match: results['username_match'],
      confidence_score: results['confidence'],
      image_hash: results['image_hash'],
      extracted_username: results['extracted_username'],
      result_data: results
    )
  end
  
  def fail!(error_message)
    update!(
      status: 'failed',
      error_message: error_message
    )
  end
  
  # Review status methods
  def pending_review?
    review_status == 'pending'
  end
  
  def reviewed?
    review_status.in?(['approved', 'rejected'])
  end
  
  def auto_approve_eligible?
    pending_review? && Time.current >= auto_approve_at
  end
  
  # Check if verification passed
  def passed?
    completed? && following_detected? && confidence_score >= 0.75
  end
  
  # Alias for completed and approved
  def verified?
    completed? && review_status == 'approved'
  end
  
  private
  
  def set_filename
    self.image_filename = screenshot.filename.to_s if screenshot.attached?
  end
  
  def set_auto_approve_time
    self.auto_approve_at ||= 6.hours.from_now
  end
end