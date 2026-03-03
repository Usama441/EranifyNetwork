class Task < ApplicationRecord
  # Associations
  belongs_to :advertiser, class_name: 'User', optional: true
  has_many :task_completions, dependent: :destroy

  # Callbacks
  before_save :cache_video_metrics, if: :should_cache_video_metrics?
  after_commit :clear_advertiser_dashboard_cache
  has_many :users, through: :task_completions
  has_many :verification_tokens, class_name: 'TaskVerificationToken', dependent: :destroy
  has_many :video_watch_sessions, dependent: :destroy
  has_many :android_install_events, dependent: :destroy

  # Validations
  validates :title, presence: true
  validates :task_type, presence: true
  validates :reward_points, numericality: { greater_than_or_equal_to: 0 }
  validates :estimated_time, numericality: { greater_than: 0 }, allow_nil: true

  # Enums
  STATUSES = %w[active paused completed archived].freeze
  TASK_TYPES = %w[social video app survey website game].freeze
  VERIFICATION_TYPES = %w[manual auto_video auto_install auto_click auto_instagram_follow].freeze

  # Scopes
  scope :active, -> { where(status: 'active') }
  scope :paused, -> { where(status: 'paused') }
  scope :completed, -> { where(status: 'completed') }
  scope :archived, -> { where(status: 'archived') }
  scope :available, -> { where('start_date IS NULL OR DATE(start_date) <= ?', Date.current) }
  scope :by_type, ->(type) { where(task_type: type) }
  scope :by_platform, ->(platform) { where(platform: platform) }

  # Platform colors mapping
  PLATFORM_COLORS = {
    'youtube' => '#ff0000',
    'youtube shorts' => '#ff0000',
    'instagram' => '#e1306c',
    'facebook' => '#1877f2',
    'tiktok' => '#000000',
    'twitter' => '#1da1f2',
    'x' => '#000000',
    'website' => '#3b82f6',
    'snapchat' => '#fffc00',
    'linkedin' => '#0a66c2',
    'pinterest' => '#e60023',
    'threads' => '#000000'
  }.freeze

  # Instance methods
  def active?
    status == 'active'
  end

  def paused?
    status == 'paused'
  end

  def completed?
    status == 'completed'
  end

  def available?
    active? && (start_date.nil? || start_date.to_date <= Date.current) && 
      (end_date.nil? || end_date.to_date >= Date.current)
  end

  def can_be_completed_by?(user)
    return false unless available?
    return false if max_users.present? && current_completions >= max_users
    return false if user.completed_tasks.include?(self)
    true
  end

  def complete_by!(user, params = {})
    completion = task_completions.create!(
      user: user,
      status: 'pending',
      proof_url: params[:proof_url],
      ip_address: params[:ip_address],
      submission_data: params[:submission_data]
    )
    increment!(:current_completions)
    completion
  end

  def platform_color
    PLATFORM_COLORS[platform.to_s.downcase] || color || '#3b82f6'
  end

  def estimated_time_formatted
    return '~5 mins' if estimated_time.blank?
    
    if estimated_time < 60
      "~#{estimated_time} mins"
    else
      hours = estimated_time / 60
      mins = estimated_time % 60
      mins > 0 ? "~#{hours}h #{mins}m" : "~#{hours}h"
    end
  end

  def proof_required?
    proof_required
  end

  def auto_verification?
    verification_type.start_with?('auto_')
  end

  # ============================================================
  # VIDEO TASK METHODS
  # ============================================================

  # Video type constants
  VIDEO_TYPES = %w[shorts short medium long extra_long].freeze

  # Get video type based on duration (computed from video_duration column)
  # Returns 'shorts' as default for nil/zero duration to handle edge cases
  def video_type
    return 'shorts' if video_duration.nil? || video_duration <= 0
    PlatformPreviewService.determine_video_type(video_duration)
  end

  # Get video duration in seconds (SINGLE SOURCE OF TRUTH - video_duration column only)
  def video_duration_seconds
    video_duration || 0
  end

  # Check if video task is properly configured
  # More lenient - only requires verification_type and some video reference
  def valid_video_task?
    return false unless verification_type == 'auto_video'
    return false unless video_url.present? || video_id.present? || url.present?
    # video_duration is optional - will default to shorts behavior if missing
    true
  end
  
  # Get effective video URL (fallback to url column if video_url is empty)
  def effective_video_url
    video_url.presence || url
  end
  
  # Get effective video ID (from video_id column or extracted from URL)
  def effective_video_id
    video_id.presence || PlatformPreviewService.extract_youtube_id(effective_video_url)
  end

  # Check if task is auto_video type
  def auto_video?
    verification_type == 'auto_video'
  end

  # Video type display name
  def video_type_display
    case video_type
    when 'shorts' then 'YouTube Shorts'
    when 'short' then 'Short Video'
    when 'medium' then 'Medium Video'
    when 'long' then 'Long Video'
    when 'extra_long' then 'Extra Long Video'
    else 'Video'
    end
  end

  # Heartbeat interval for this video type (milliseconds)
  def heartbeat_interval_ms
    PlatformPreviewService.heartbeat_interval_ms(video_type)
  end

  # Formatted required watch time for display
  def required_watch_time_display
    PlatformPreviewService.format_duration(required_watch_seconds || 0)
  end

  # Formatted video duration for display
  def video_duration_display
    PlatformPreviewService.format_duration(video_duration || 0)
  end

  # Checkpoint interval for this video (in seconds)
  def checkpoint_interval
    PlatformPreviewService.checkpoint_interval(video_type)
  end

  # Maximum checkpoints allowed for this video
  def max_checkpoints
    PlatformPreviewService.max_checkpoints(video_type)
  end

  # Resume window in hours for this video type
  def resume_window_hours
    PlatformPreviewService.resume_window_hours(video_type)
  end

  # Check if video supports checkpoints (long/extra_long)
  def supports_checkpoints?
    checkpoint_interval.present?
  end

  # ============================================================
  # INSTAGRAM FOLLOW TASK METHODS
  # ============================================================

  # Check if task is instagram follow type
  def instagram_follow?
    verification_type == 'auto_instagram_follow' || 
      (platform.to_s.downcase == 'instagram' && instagram_follow_action?)
  end
  
  # Check if task has instagram follow action in task_actions
  def instagram_follow_action?
    task_actions = metadata&.dig('task_actions') || [metadata&.dig('task_action')].compact
    task_actions.map(&:to_s).any? { |a| a.downcase == 'follow' }
  end

  # Confidence threshold for auto-approval
  def min_confidence_threshold
    verification_confidence_threshold || 0.75
  end

  # Class methods
  def self.task_types_for_select
    TASK_TYPES.map { |type| [type.humanize, type] }
  end

  def self.platforms_for_select
    PLATFORM_COLORS.keys.map { |platform| [platform.humanize, platform] }
  end

  def self.calculate_daily_limit(total_users, start_date, end_date)
    return 0 if total_users.blank? || start_date.blank? || end_date.blank?
    
    total = total_users.to_i
    start_dt = start_date.is_a?(String) ? Date.parse(start_date) : start_date.to_date
    end_dt = end_date.is_a?(String) ? Date.parse(end_date) : end_date.to_date
    
    days = (end_dt - start_dt).to_i + 1
    days = 1 if days < 1
    
    (total.to_f / days).ceil
  end

  private

  def clear_advertiser_dashboard_cache
    Advertiser::DashboardDataService.clear_cache(advertiser_id) if advertiser_id.present?
  end

  # Video metrics caching callback
  def should_cache_video_metrics?
    video_duration.present? && 
    (video_duration_changed? || min_watch_percentage.nil? || required_watch_seconds.nil?)
  end

  def cache_video_metrics
    self.min_watch_percentage = PlatformPreviewService.min_watch_percentage_for_type(video_type)
    self.required_watch_seconds = (video_duration * min_watch_percentage / 100.0).ceil
  end
end
