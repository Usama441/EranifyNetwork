class VideoWatchSession < ApplicationRecord
  # Constants
  MAX_SEEKS = 3
  CHECKPOINT_INTERVAL = 300  # 5 minutes in seconds
  MAX_CHECKPOINTS = 5
  SESSION_EXPIRY = 2.hours
  RESUME_WINDOW_LONG = 24.hours
  RESUME_WINDOW_EXTRA_LONG = 48.hours

  # Associations
  belongs_to :user
  belongs_to :task

  # Enums
  enum :status, { started: 'started', completed: 'completed', abandoned: 'abandoned' }

  # Validations
  validates :session_token, presence: true, uniqueness: true
  validates :video_id, presence: true
  validates :video_duration, presence: true, numericality: { greater_than: 0 }

  # Callbacks
  before_validation :generate_session_token, on: :create

  # Scopes
  scope :active, -> { started.where('created_at > ?', SESSION_EXPIRY.ago) }
  scope :completed_sessions, -> { completed }
  scope :verified_sessions, -> { where.not(verified_at: nil) }
  scope :for_user_task, ->(user, task) { where(user: user, task: task) }
  scope :recent, -> { order(created_at: :desc) }

  # Calculate watch percentage
  def calculate_watch_percentage!
    return if watch_duration.nil? || video_duration.nil? || video_duration.zero?

    percentage = (watch_duration.to_f / video_duration) * 100
    update!(watch_percentage: [percentage, 100].min)
  end

  # Check if video was watched completely (95% threshold)
  def fully_watched?
    watch_percentage && watch_percentage >= 95.0
  end

  # Mark as completed
  def complete!(actual_duration: nil)
    duration = actual_duration || video_duration

    update!(
      status: 'completed',
      completed_at: Time.current,
      watch_duration: duration,
      watch_percentage: 100.0,
      verified_at: Time.current
    )
  end

  # Mark as abandoned
  def abandon!
    update!(
      status: 'abandoned',
      watch_duration: calculate_current_watch_time
    )
    calculate_watch_percentage!
  end

  # Mark as verified
  def mark_verified!
    update!(verified_at: Time.current)
  end

  # Session expired?
  def expired?
    started_at && started_at < 30.minutes.ago
  end

  # Time elapsed since start
  def elapsed_time
    return 0 unless started_at
    (Time.current - started_at).to_i
  end

  # Remaining time to watch
  def remaining_time
    return video_duration unless watch_duration
    [video_duration - watch_duration, 0].max
  end

  # Progress percentage
  def progress_percentage
    return 0 if video_duration.nil? || video_duration.zero?
    return watch_percentage if watch_percentage.present?

    ((watch_duration.to_f / video_duration) * 100).round
  end

  # ============================================================
  # SEEK TRACKING METHODS
  # ============================================================

  # Check for existing active session (prevents multiple tabs)
  def self.active_session_for?(user, task)
    active.for_user_task(user, task).exists?
  end

  # Get or create session (allows resume for long videos)
  def self.get_or_create(user, task, params = {})
    # Check for existing resumable session (for long videos)
    existing = find_resumable_session(user, task)
    
    if existing
      existing.update!(resumed_at: Time.current)
      return existing
    end

    # Auto-cleanup any stale active sessions before creating new one
    # This prevents "active session exists" conflicts
    cleanup_stale_sessions(user, task)

    # Create new session with fallback values
    create!(
      user: user,
      task: task,
      video_id: task.effective_video_id,
      video_platform: task.video_platform || task.platform || 'youtube',
      video_duration: task.video_duration || 60,  # Default to 60 seconds
      started_at: Time.current,
      ip_address: params[:ip_address],
      device_fingerprint: params[:device_fingerprint],
      status: 'started'
    )
  end

  # Clean up stale sessions for a user/task combination
  # Sessions become stale if they're older than SESSION_EXPIRY
  def self.cleanup_stale_sessions(user, task)
    # Find and abandon any old started sessions
    stale_sessions = for_user_task(user, task)
                     .started
                     .where('created_at < ?', SESSION_EXPIRY.ago)
    
    stale_sessions.find_each do |session|
      session.update!(
        status: 'abandoned',
        abandoned_at: Time.current
      )
    end

    # Also clean up any sessions that might be blocking (within expiry window but inactive)
    # These are sessions that started but never got any heartbeats (user closed tab)
    blocking_sessions = for_user_task(user, task)
                        .started
                        .where('created_at > ?', SESSION_EXPIRY.ago)
                        .where('created_at < ?', 5.minutes.ago)
                        .where(checkpoint_data: {})
    
    blocking_sessions.find_each do |session|
      session.update!(
        status: 'abandoned',
        abandoned_at: Time.current
      )
    end
  end

  # Find a session that can be resumed
  def self.find_resumable_session(user, task)
    return nil unless task.supports_checkpoints?

    resume_window = task.video_type == 'extra_long' ? RESUME_WINDOW_EXTRA_LONG : RESUME_WINDOW_LONG
    
    for_user_task(user, task)
      .started
      .where('updated_at > ?', resume_window.ago)
      .where.not(checkpoint_data: {})
      .order(updated_at: :desc)
      .first
  end

  # Flag a seek event
  def flag_seek!
    increment!(:seek_count)
    if seek_count >= MAX_SEEKS
      update!(seek_flagged_at: Time.current)
    end
    seek_count
  end

  # Check if session has seek violation
  def seek_violation?
    seek_count >= MAX_SEEKS
  end

  # Remaining seeks allowed
  def remaining_seeks
    [MAX_SEEKS - seek_count, 0].max
  end

  # ============================================================
  # CHECKPOINT METHODS (for long/extra_long videos)
  # ============================================================

  # Save checkpoint for long videos
  def save_checkpoint!(current_time, progress_data)
    return false unless task&.supports_checkpoints?
    return false if checkpoint_count >= task.max_checkpoints

    self.checkpoint_data = {
      last_time: current_time,
      progress_percentage: progress_data[:percentage],
      heartbeat_count: progress_data[:heartbeat_count],
      saved_at: Time.current.iso8601
    }
    self.last_checkpoint_at = Time.current
    self.checkpoint_count += 1
    save!
  end

  # Restore from checkpoint
  def restore_from_checkpoint
    return nil unless checkpoint_data.present?

    {
      resume_time: checkpoint_data['last_time'],
      progress: checkpoint_data['progress_percentage'],
      was_interrupted: true,
      saved_at: checkpoint_data['saved_at']
    }
  end

  # Check if can resume from checkpoint
  def can_resume?
    return false unless task&.supports_checkpoints?
    return false unless checkpoint_data.present?
    
    resume_window = task.video_type == 'extra_long' ? RESUME_WINDOW_EXTRA_LONG : RESUME_WINDOW_LONG
    last_checkpoint_at && last_checkpoint_at > resume_window.ago
  end

  # Formatted resume time
  def resume_time_display
    data = restore_from_checkpoint
    return nil unless data
    
    minutes = (data[:resume_time] / 60).to_i
    seconds = (data[:resume_time] % 60).to_i
    "#{minutes}:#{seconds.to_s.rjust(2, '0')}"
  end

  # ============================================================
  # SESSION STATUS METHODS
  # ============================================================

  # Mark session as abandoned with timestamp
  def abandon_session!
    update!(
      status: 'abandoned',
      abandoned_at: Time.current
    )
    calculate_watch_percentage!
  end

  # Complete session with validation
  def complete_session!(actual_duration:)
    update!(
      status: 'completed',
      completed_at: Time.current,
      watch_duration: actual_duration,
      verified_at: Time.current
    )
    calculate_watch_percentage!
  end

  # Check session validity
  def valid_for_completion?
    return false if expired?
    return false if seek_violation?
    true
  end

  # Session expired based on task type
  def session_expired?
    return started_at < SESSION_EXPIRY.ago if task&.video_type == 'shorts'
    started_at < SESSION_EXPIRY.ago
  end

  private

  def generate_session_token
    self.session_token ||= SecureRandom.uuid
  end

  def calculate_current_watch_time
    return 0 unless started_at
    [(Time.current - started_at).to_i, video_duration].min
  end
end