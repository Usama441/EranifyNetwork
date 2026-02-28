class CampaignDraft < ApplicationRecord
  # Constants
  EXPIRATION_DAYS = 7
  
  # Associations
  belongs_to :user
  
  # Scopes
  scope :recent, -> { order(updated_at: :desc) }
  scope :not_expired, -> { where('expires_at IS NULL OR expires_at > ?', Time.current) }
  scope :expired, -> { where('expires_at IS NOT NULL AND expires_at <= ?', Time.current) }
  
  # Validations
  validates :draft_data, presence: true
  
  # Callbacks
  before_create :set_expiration
  
  # Class methods
  def self.for_user(user)
    where(user: user).not_expired.recent
  end
  
  def self.cleanup_expired!
    expired.destroy_all
  end
  
  # Instance methods
  def progress_percentage
    return 0 if current_step.blank?
    
    steps = %w[platform task_type details timing audience budget verification]
    current_index = steps.index(current_step) || 0
    ((current_index + 1).to_f / steps.length * 100).round
  end
  
  def step_number
    steps = %w[platform task_type details timing audience budget verification]
    current_index = steps.index(current_step) || 0
    current_index + 1
  end
  
  def total_steps
    7
  end
  
  def platform_data
    PlatformPreviewService.get_platform_data(platform)
  end
  
  def task_types
    draft_data['task_types'] || []
  end
  
  def total_users
    draft_data['total_users']
  end
  
  def total_budget
    draft_data['total_budget'] || 0
  end
  
  def cover_image_url
    draft_data['cover_image_url']
  end
  
  def expired?
    expires_at.present? && expires_at <= Time.current
  end
  
  def extend_expiration!
    update!(expires_at: EXPIRATION_DAYS.days.from_now)
  end
  
  # Restore session from draft
  def restore_to_session(session)
    draft_data.each do |key, value|
      session[:"campaign_#{key}"] = value
    end
  end
  
  # Create draft from session
  def self.create_from_session(user, session, current_step)
    draft_data = {
      'platform' => session[:campaign_platform],
      'task_types' => session[:campaign_task_types],
      'title' => session[:campaign_title],
      'link' => session[:campaign_link],
      'instructions' => session[:campaign_instructions],
      'total_users' => session[:campaign_total_users],
      'daily_limit' => session[:campaign_daily_limit],
      'start_date' => session[:campaign_start_date],
      'end_date' => session[:campaign_end_date],
      'proof_required' => session[:campaign_proof_required],
      'proof_type' => session[:campaign_proof_type],
      'manual_approval' => session[:campaign_manual_approval],
      'cover_image_url' => session[:campaign_cover_image_url]
    }
    
    create!(
      user: user,
      draft_data: draft_data.compact,
      current_step: current_step,
      platform: session[:campaign_platform],
      title: session[:campaign_title]
    )
  end
  
  private
  
  def set_expiration
    self.expires_at ||= EXPIRATION_DAYS.days.from_now
  end
end