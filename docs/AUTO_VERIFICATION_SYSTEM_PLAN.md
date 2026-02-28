# Auto Verification System - Complete Implementation Plan

## 📋 Overview

This document outlines the complete implementation plan for the **Auto Verification System** in Earnyfy. The system handles three types of task verifications:

| # | Task Type | Verification Method | Auto/Manual | Priority |
|---|-----------|---------------------|-------------|----------|
| 1 | **Android App Install** | Google Play Install Referrer API | ✅ Auto | High |
| 2 | **YouTube Shorts/Video** | YouTube iframe API + Timer | ✅ Auto | High |
| 3 | **Website Tasks** | Unique tracking links + Click tracking | ✅ Auto | High |

---

## 🏗️ System Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          EARNYFY PLATFORM                                    │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐                   │
│  │   Earner     │    │   Advertiser │    │    Admin     │                   │
│  │   Dashboard  │    │   Dashboard  │    │   Panel      │                   │
│  └──────┬───────┘    └──────┬───────┘    └──────────────┘                   │
│         │                   │                                                │
│         ▼                   ▼                                                │
│  ┌──────────────────────────────────────────────────────────────────────┐   │
│  │                        VERIFICATION SERVICE                           │   │
│  │  ┌─────────────────┐ ┌─────────────────┐ ┌─────────────────┐         │   │
│  │  │ Android Install │ │  Video Watch    │ │  Website Click  │         │   │
│  │  │   Verifier      │ │   Verifier      │ │   Verifier      │         │   │
│  │  └────────┬────────┘ └────────┬────────┘ └────────┬────────┘         │   │
│  └───────────┼───────────────────┼───────────────────┼──────────────────┘   │
│              │                   │                   │                       │
│              ▼                   ▼                   ▼                       │
│  ┌──────────────────────────────────────────────────────────────────────┐   │
│  │                      POINTS RELEASE SERVICE                           │   │
│  │              (Auto-credit wallet + Notify Advertiser)                 │   │
│  └──────────────────────────────────────────────────────────────────────┘   │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 📊 Phase 1: Database Schema

### 1.1 New Migration: Add Verification Fields to Tasks

```ruby
# db/migrate/20260225100000_add_verification_fields_to_tasks.rb

class AddVerificationFieldsToTasks < ActiveRecord::Migration[8.0]
  def change
    # Add verification type enum
    add_column :tasks, :verification_type, :string, default: 'manual'
    
    # For Video Tasks (YouTube Shorts)
    add_column :tasks, :video_url, :string
    add_column :tasks, :video_duration, :integer          # Duration in seconds
    add_column :tasks, :video_platform, :string           # youtube, vimeo, custom
    add_column :tasks, :video_id, :string                 # YouTube video ID
    
    # For Android App Install Tasks
    add_column :tasks, :android_package_name, :string     # e.g., com.example.app
    add_column :tasks, :play_store_url, :string
    
    # For Website Tasks
    add_column :tasks, :target_url, :string               # Advertiser website URL
    add_column :tasks, :token_expiry_hours, :integer, default: 24
    
    # Add indexes
    add_index :tasks, :verification_type
    add_index :tasks, :android_package_name
  end
end
```

### 1.2 New Migration: Task Verification Tokens

```ruby
# db/migrate/20260225100100_create_task_verification_tokens.rb

class CreateTaskVerificationTokens < ActiveRecord::Migration[8.0]
  def change
    create_table :task_verification_tokens do |t|
      t.references :user, null: false, foreign_key: true
      t.references :task, null: false, foreign_key: true
      
      # Unique secure token
      t.string :token, null: false, index: { unique: true }
      
      # Tracking timestamps
      t.datetime :clicked_at
      t.datetime :verified_at
      t.datetime :expires_at, null: false
      
      # Fraud prevention
      t.string :ip_address
      t.string :user_agent
      t.string :device_fingerprint
      t.string :referrer_source
      
      # Status
      t.string :status, default: 'pending'  # pending, clicked, verified, expired
      
      t.timestamps
    end
    
    add_index :task_verification_tokens, [:user_id, :task_id], unique: true
    add_index :task_verification_tokens, :expires_at
    add_index :task_verification_tokens, :status
  end
end
```

### 1.3 New Migration: Android Install Events

```ruby
# db/migrate/20260225100200_create_android_install_events.rb

class CreateAndroidInstallEvents < ActiveRecord::Migration[8.0]
  def change
    create_table :android_install_events do |t|
      t.references :user, null: false, foreign_key: true
      t.references :task, null: false, foreign_key: true
      
      # Google Play Install Referrer Data
      t.string :install_referrer              # The referrer string
      t.string :package_name                  # Android package name
      
      # Timestamps from Google Play
      t.datetime :click_timestamp             # When user clicked ad/link
      t.datetime :install_timestamp           # When app was installed
      
      # Verification
      t.datetime :verified_at
      t.string :status, default: 'pending'    # pending, verified, rejected
      
      # Raw referrer data (JSON)
      t.jsonb :referrer_data, default: {}
      
      # Additional tracking
      t.string :ip_address
      t.string :device_id
      
      t.timestamps
    end
    
    add_index :android_install_events, [:user_id, :task_id], unique: true
    add_index :android_install_events, :install_referrer
    add_index :android_install_events, :status
  end
end
```

### 1.4 New Migration: Video Watch Sessions

```ruby
# db/migrate/20260225100300_create_video_watch_sessions.rb

class CreateVideoWatchSessions < ActiveRecord::Migration[8.0]
  def change
    create_table :video_watch_sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.references :task, null: false, foreign_key: true
      
      # Video details
      t.string :video_id                     # YouTube video ID
      t.string :video_platform               # youtube, vimeo, custom
      t.integer :video_duration              # Total video duration (seconds)
      
      # Watch tracking
      t.datetime :started_at
      t.datetime :completed_at
      t.integer :watch_duration              # Actual watch time (seconds)
      t.decimal :watch_percentage, precision: 5, scale: 2  # % watched
      
      # Session tracking
      t.string :session_token, index: { unique: true }
      t.string :ip_address
      t.string :device_fingerprint
      
      # Status
      t.string :status, default: 'started'   # started, completed, abandoned
      
      # Verification
      t.datetime :verified_at
      
      t.timestamps
    end
    
    add_index :video_watch_sessions, [:user_id, :task_id]
    add_index :video_watch_sessions, [:user_id, :task_id, :status]
    add_index :video_watch_sessions, :session_token
  end
end
```

### 1.5 New Migration: Add Auto Verification Fields to Task Completions

```ruby
# db/migrate/20260225100400_add_auto_verification_to_task_completions.rb

class AddAutoVerificationToTaskCompletions < ActiveRecord::Migration[8.0]
  def change
    # Verification method tracking
    add_column :task_completions, :verification_method, :string
    add_column :task_completions, :auto_verified_at, :datetime
    
    # Store verification data (flexible JSON for different types)
    add_column :task_completions, :verification_data, :jsonb, default: {}
    
    # Reference to specific verification record
    add_column :task_completions, :verification_token_id, :bigint
    add_column :task_completions, :video_session_id, :bigint
    add_column :task_completions, :install_event_id, :bigint
    
    add_index :task_completions, :verification_method
    add_index :task_completions, :auto_verified_at
  end
end
```

---

## 🧩 Phase 2: Models

### 2.1 Task Model Updates

```ruby
# app/models/task.rb - Add these to existing model

class Task < ApplicationRecord
  # ... existing code ...
  
  # NEW: Verification Type Enum
  enum :verification_type, { 
    manual: 'manual',              # Manual proof review
    auto_video: 'auto_video',      # YouTube/Video auto-verify
    android_install: 'android_install',  # Android app install
    website_click: 'website_click' # Website visit tracking
  }
  
  # NEW: Associations
  has_many :verification_tokens, class_name: 'TaskVerificationToken'
  has_many :android_install_events
  has_many :video_watch_sessions
  
  # NEW: Scopes
  scope :by_verification_type, ->(type) { where(verification_type: type) }
  scope :auto_verifiable, -> { where(verification_type: ['auto_video', 'android_install', 'website_click']) }
  
  # NEW: Instance Methods
  
  # Check if task is auto-verifiable
  def auto_verifiable?
    %w[auto_video android_install website_click].include?(verification_type)
  end
  
  # Generate unique tracking link for website tasks
  def generate_tracking_link(user)
    return nil unless website_click?
    
    token = verification_tokens.create!(
      user: user,
      token: SecureRandom.urlsafe_base64(32),
      expires_at: token_expiry_hours.hours.from_now
    )
    
    "#{Rails.application.config.base_url}/r/#{token.token}"
  end
  
  # Get video embed URL (YouTube)
  def video_embed_url
    return nil unless video_url.present?
    
    if video_platform == 'youtube'
      "https://www.youtube.com/embed/#{video_id}?enablejsapi=1&controls=0&modestbranding=1&rel=0"
    else
      video_url
    end
  end
  
  # Validate video task setup
  def valid_video_task?
    auto_video? && video_url.present? && video_duration.present?
  end
  
  # Validate android task setup  
  def valid_android_task?
    android_install? && android_package_name.present?
  end
  
  # Validate website task setup
  def valid_website_task?
    website_click? && target_url.present?
  end
end
```

### 2.2 TaskVerificationToken Model

```ruby
# app/models/task_verification_token.rb

class TaskVerificationToken < ApplicationRecord
  # Associations
  belongs_to :user
  belongs_to :task
  
  # Enums
  enum :status, { pending: 'pending', clicked: 'clicked', verified: 'verified', expired: 'expired' }
  
  # Validations
  validates :token, presence: true, uniqueness: true
  validates :expires_at, presence: true
  
  # Callbacks
  before_validation :generate_token, on: :create
  
  # Scopes
  scope :valid, -> { where(status: ['pending', 'clicked']).where('expires_at > ?', Time.current) }
  scope :expired, -> { where('expires_at < ?', Time.current) }
  
  # Check if token is valid for verification
  def valid_for_verification?
    return false if expired?
    return false if verified?
    true
  end
  
  # Check if expired
  def expired?
    expires_at < Time.current
  end
  
  # Mark as clicked
  def mark_clicked!(ip_address:, user_agent: nil, device_fingerprint: nil)
    update!(
      clicked_at: Time.current,
      ip_address: ip_address,
      user_agent: user_agent,
      device_fingerprint: device_fingerprint,
      status: 'clicked'
    )
  end
  
  # Mark as verified
  def mark_verified!
    update!(
      verified_at: Time.current,
      status: 'verified'
    )
  end
  
  # Expire the token
  def expire!
    update!(status: 'expired')
  end
  
  private
  
  def generate_token
    self.token ||= SecureRandom.urlsafe_base64(32)
  end
end
```

### 2.3 AndroidInstallEvent Model

```ruby
# app/models/android_install_event.rb

class AndroidInstallEvent < ApplicationRecord
  # Associations
  belongs_to :user
  belongs_to :task
  
  # Enums
  enum :status, { pending: 'pending', verified: 'verified', rejected: 'rejected' }
  
  # Validations
  validates :install_referrer, presence: true, allow_nil: true
  validates :package_name, presence: true
  
  # Scopes
  scope :pending_verification, -> { pending }
  scope :verified_installs, -> { verified }
  
  # Verify the install
  def verify!
    return false if verified?
    
    update!(
      status: 'verified',
      verified_at: Time.current
    )
  end
  
  # Check if install is from our campaign
  def from_our_campaign?
    return false unless install_referrer.present?
    
    # Check if referrer contains our tracking identifier
    install_referrer.include?('utm_source=earnyfy') || 
    install_referrer.include?('ref=earnyfy')
  end
  
  # Parse referrer data
  def parsed_referrer_data
    return {} unless install_referrer.present?
    
    # Parse utm parameters
    install_referrer.split('&').each_with_object({}) do |pair, hash|
      key, value = pair.split('=')
      hash[key] = value if key && value
    end
  end
  
  # Time between click and install
  def install_delay
    return nil unless click_timestamp && install_timestamp
    
    install_timestamp - click_timestamp
  end
end
```

### 2.4 VideoWatchSession Model

```ruby
# app/models/video_watch_session.rb

class VideoWatchSession < ApplicationRecord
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
  scope :active, -> { started.where('created_at > ?', 30.minutes.ago) }
  scope :completed_sessions, -> { completed }
  
  # Calculate watch percentage
  def calculate_watch_percentage!
    return if watch_duration.nil? || video_duration.nil? || video_duration.zero?
    
    percentage = (watch_duration.to_f / video_duration) * 100
    update!(watch_percentage: [percentage, 100].min)
  end
  
  # Check if video was watched completely
  def fully_watched?
    watch_percentage && watch_percentage >= 95.0  # 95% threshold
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
  
  private
  
  def generate_session_token
    self.session_token ||= SecureRandom.uuid
  end
  
  def calculate_current_watch_time
    return 0 unless started_at
    [(Time.current - started_at).to_i, video_duration].min
  end
end
```

---

## 🔧 Phase 3: Services

### 3.1 Auto Verification Service

```ruby
# app/services/auto_verification_service.rb

class AutoVerificationService
  def initialize(task_completion)
    @task_completion = task_completion
    @task = task_completion.task
    @user = task_completion.user
  end
  
  # Main entry point
  def call
    return false unless @task.auto_verifiable?
    
    case @task.verification_type
    when 'auto_video'
      verify_video_task
    when 'android_install'
      verify_android_install
    when 'website_click'
      verify_website_click
    else
      false
    end
  end
  
  private
  
  # Video verification
  def verify_video_task
    session = VideoWatchSession.find_by(
      user: @user,
      task: @task,
      status: 'completed'
    )
    
    return false unless session&.fully_watched?
    
    auto_approve!(verification_method: 'auto_video', video_session: session)
  end
  
  # Android install verification
  def verify_android_install
    install_event = AndroidInstallEvent.find_by(
      user: @user,
      task: @task,
      status: 'verified'
    )
    
    return false unless install_event
    
    auto_approve!(verification_method: 'android_install', install_event: install_event)
  end
  
  # Website click verification
  def verify_website_click
    token = TaskVerificationToken.find_by(
      user: @user,
      task: @task,
      status: 'clicked'
    )
    
    return false unless token&.valid_for_verification?
    
    auto_approve!(verification_method: 'website_click', verification_token: token)
  end
  
  # Auto-approve and release points
  def auto_approve!(verification_method:, **options)
    ActiveRecord::Base.transaction do
      # Update task completion
      @task_completion.update!(
        status: 'approved',
        verification_method: verification_method,
        auto_verified_at: Time.current,
        verification_data: build_verification_data(options),
        verification_token_id: options[:verification_token]&.id,
        video_session_id: options[:video_session]&.id,
        install_event_id: options[:install_event]&.id,
        points_awarded: @task.reward_points,
        amount_awarded: points_to_amount(@task.reward_points),
        reviewed_at: Time.current
      )
      
      # Mark related records as verified
      options[:verification_token]&.mark_verified!
      options[:video_session]&.update!(verified_at: Time.current)
      
      # Credit user wallet
      credit_wallet!
      
      # Notify advertiser
      notify_advertiser!
      
      true
    end
  end
  
  def credit_wallet!
    @user.wallet.credit!(
      @task_completion.amount_awarded,
      transaction_type: 'earning',
      reference: @task_completion,
      description: "Task completed (auto-verified): #{@task.title}"
    )
    
    # Update streak
    @user.streak&.update_streak!
    
    # Process referral bonus
    ReferralBonusJob.perform_later(@user.id, @task_completion.points_awarded) if @user.referrer.present?
  end
  
  def notify_advertiser!
    AdvertiserNotificationJob.perform_later(
      advertiser_id: @task.advertiser_id,
      event_type: 'task_completed',
      data: {
        task_id: @task.id,
        task_title: @task.title,
        user_id: @user.id,
        completion_id: @task_completion.id,
        points_awarded: @task_completion.points_awarded,
        verified_at: @task_completion.auto_verified_at,
        verification_method: @task_completion.verification_method
      }
    )
  end
  
  def build_verification_data(options)
    data = { verification_method: options[:verification_method] }
    
    if options[:video_session]
      data[:video] = {
        video_id: options[:video_session].video_id,
        watch_duration: options[:video_session].watch_duration,
        watch_percentage: options[:video_session].watch_percentage
      }
    end
    
    if options[:install_event]
      data[:install] = {
        package_name: options[:install_event].package_name,
        install_referrer: options[:install_event].install_referrer,
        install_timestamp: options[:install_event].install_timestamp
      }
    end
    
    if options[:verification_token]
      data[:click] = {
        token: options[:verification_token].token,
        clicked_at: options[:verification_token].clicked_at,
        ip_address: options[:verification_token].ip_address
      }
    end
    
    data
  end
  
  def points_to_amount(points)
    points * SystemSetting.points_to_rupee_rate
  end
end
```

### 3.2 Video Verification Service

```ruby
# app/services/video_verification_service.rb

class VideoVerificationService
  attr_reader :errors
  
  def initialize(user, task, params = {})
    @user = user
    @task = task
    @params = params
    @errors = []
  end
  
  # Start watching video
  def start_session
    return invalid_task_error unless @task.auto_video?
    return already_completed_error if already_completed?
    return invalid_video_error unless @task.valid_video_task?
    
    session = VideoWatchSession.create!(
      user: @user,
      task: @task,
      video_id: @task.video_id,
      video_platform: @task.video_platform || 'youtube',
      video_duration: @task.video_duration,
      started_at: Time.current,
      ip_address: @params[:ip_address],
      device_fingerprint: @params[:device_fingerprint],
      status: 'started'
    )
    
    { success: true, session_token: session.session_token }
  rescue ActiveRecord::RecordInvalid => e
    @errors << e.message
    { success: false, errors: @errors }
  end
  
  # Complete video watching
  def complete_session(session_token, watch_duration:)
    @session = VideoWatchSession.find_by(
      session_token: session_token,
      user: @user,
      task: @task
    )
    
    return invalid_session_error unless @session
    return session_expired_error if session_expired?
    return invalid_watch_duration unless valid_watch_duration?(watch_duration)
    
    ActiveRecord::Base.transaction do
      @session.complete!(actual_duration: watch_duration)
      
      # Create task completion
      task_completion = TaskCompletion.create!(
        user: @user,
        task: @task,
        status: 'pending',
        completed_at: Time.current,
        ip_address: @params[:ip_address],
        video_session_id: @session.id,
        verification_method: 'auto_video'
      )
      
      # Auto-verify
      AutoVerificationService.new(task_completion).call
      
      { success: true, points_awarded: task_completion.points_awarded }
    end
  rescue => e
    @errors << e.message
    { success: false, errors: @errors }
  end
  
  # Heartbeat to track active watching
  def heartbeat(session_token)
    @session = VideoWatchSession.find_by(
      session_token: session_token,
      user: @user
    )
    
    return { success: false } unless @session
    
    # Update watch duration
    current_duration = @session.watch_duration.to_i + 5 # 5 second heartbeat
    @session.update!(watch_duration: current_duration)
    @session.calculate_watch_percentage!
    
    { success: true, watch_percentage: @session.watch_percentage }
  end
  
  private
  
  def already_completed?
    TaskCompletion.exists?(user: @user, task: @task)
  end
  
  def session_expired?
    @session.started_at < 30.minutes.ago
  end
  
  def valid_watch_duration?(duration)
    duration >= @task.video_duration * 0.95 # At least 95% watched
  end
  
  def invalid_task_error
    @errors << "Invalid task type for video verification"
    { success: false, errors: @errors }
  end
  
  def already_completed_error
    @errors << "Task already completed"
    { success: false, errors: @errors }
  end
  
  def invalid_video_error
    @errors << "Video task is not properly configured"
    { success: false, errors: @errors }
  end
  
  def invalid_session_error
    @errors << "Invalid or expired session"
    { success: false, errors: @errors }
  end
  
  def session_expired_error
    @errors << "Session has expired"
    { success: false, errors: @errors }
  end
  
  def invalid_watch_duration
    @errors << "Video was not watched completely"
    { success: false, errors: @errors }
  end
end
```

### 3.3 Website Click Verification Service

```ruby
# app/services/website_click_verification_service.rb

class WebsiteClickVerificationService
  attr_reader :errors
  
  def initialize(user, task, params = {})
    @user = user
    @task = task
    @params = params
    @errors = []
  end
  
  # Generate tracking link
  def generate_tracking_link
    return invalid_task_error unless @task.website_click?
    return invalid_website_error unless @task.valid_website_task?
    
    token = TaskVerificationToken.create!(
      user: @user,
      task: @task,
      expires_at: @task.token_expiry_hours.hours.from_now,
      status: 'pending'
    )
    
    { 
      success: true, 
      tracking_url: build_tracking_url(token.token),
      expires_at: token.expires_at
    }
  rescue => e
    @errors << e.message
    { success: false, errors: @errors }
  end
  
  # Process click from tracking link
  def process_click(token_string, ip_address:, user_agent: nil, device_fingerprint: nil)
    @token = TaskVerificationToken.find_by(token: token_string)
    
    return invalid_token_error unless @token
    return expired_token_error if @token.expired?
    return already_verified_error if @token.verified?
    
    # Check for duplicate IP (fraud prevention)
    if ip_already_used?(ip_address)
      return duplicate_ip_error
    end
    
    ActiveRecord::Base.transaction do
      @token.mark_clicked!(
        ip_address: ip_address,
        user_agent: user_agent,
        device_fingerprint: device_fingerprint
      )
      
      # Auto-verify if configured (immediate verification on click)
      if immediate_verification?
        auto_verify_click
      end
      
      { 
        success: true, 
        redirect_url: @task.target_url,
        verified: immediate_verification?
      }
    end
  end
  
  private
  
  def build_tracking_url(token)
    "#{Rails.application.config.base_url}/r/#{token}"
  end
  
  def immediate_verification?
    # Can be configured per task
    @task.metadata['immediate_verification'] != false
  end
  
  def auto_verify_click
    task_completion = TaskCompletion.create!(
      user: @user,
      task: @task,
      status: 'pending',
      completed_at: Time.current,
      ip_address: @params[:ip_address],
      verification_token_id: @token.id,
      verification_method: 'website_click'
    )
    
    @token.mark_verified!
    AutoVerificationService.new(task_completion).call
  end
  
  def ip_already_used?(ip_address)
    return false unless ip_address.present?
    
    TaskVerificationToken.joins(:task)
      .where(task: { id: @task.id })
      .where(ip_address: ip_address)
      .where.not(user: @user)
      .exists?
  end
  
  def invalid_task_error
    @errors << "Invalid task type for website verification"
    { success: false, errors: @errors }
  end
  
  def invalid_website_error
    @errors << "Website task is not properly configured"
    { success: false, errors: @errors }
  end
  
  def invalid_token_error
    @errors << "Invalid tracking link"
    { success: false, errors: @errors }
  end
  
  def expired_token_error
    @errors << "Tracking link has expired"
    { success: false, errors: @errors }
  end
  
  def already_verified_error
    @errors << "This link has already been used"
    { success: false, errors: @errors }
  end
  
  def duplicate_ip_error
    @errors << "This IP address has already been used for this task"
    { success: false, errors: @errors }
  end
end
```

---

## 🌐 Phase 4: Controllers & Routes

### 4.1 Routes Configuration

```ruby
# config/routes.rb - Add these routes

Rails.application.routes.draw do
  # ... existing routes ...
  
  # ==============================================
  # AUTO VERIFICATION ROUTES
  # ==============================================
  
  # Public redirect endpoint (no auth required)
  get '/r/:token', to: 'redirects#track_and_redirect', as: :tracking_redirect
  
  # API endpoints for verification callbacks
  namespace :api do
    namespace :v1 do
      # Android install verification
      post '/android_install', to: 'verifications#android_install'
      
      # Video completion callback
      post '/video_complete', to: 'verifications#video_complete'
      
      # Video heartbeat (for tracking)
      post '/video_heartbeat', to: 'verifications#video_heartbeat'
    end
  end
  
  # Earner authenticated routes
  namespace :earner do
    resources :tasks do
      member do
        # Video task endpoints
        post :start_video
        post :complete_video
        
        # Website task endpoints
        get :tracking_link
      end
    end
  end
end
```

### 4.2 Redirects Controller

```ruby
# app/controllers/redirects_controller.rb

class RedirectsController < ApplicationController
  skip_before_action :authenticate_user!, only: [:track_and_redirect]
  skip_before_action :verify_authenticity_token, only: [:track_and_redirect]
  
  # Track click and redirect to target URL
  def track_and_redirect
    token = TaskVerificationToken.find_by(token: params[:token])
    
    unless token
      redirect_to root_path, alert: "Invalid or expired link"
      return
    end
    
    if token.expired?
      redirect_to root_path, alert: "This link has expired"
      return
    end
    
    if token.verified?
      redirect_to root_path, alert: "This link has already been used"
      return
    end
    
    # Process the click
    service = WebsiteClickVerificationService.new(token.user, token.task)
    result = service.process_click(
      params[:token],
      ip_address: request.remote_ip,
      user_agent: request.user_agent,
      device_fingerprint: fingerprint_from_params
    )
    
    if result[:success]
      # Redirect to advertiser website
      redirect_to result[:redirect_url], allow_other_host: true, status: 302
    else
      redirect_to root_path, alert: result[:errors].join(", ")
    end
  end
  
  private
  
  def fingerprint_from_params
    # Can be passed from frontend for better fraud detection
    params[:fingerprint]
  end
end
```

### 4.3 API Verifications Controller

```ruby
# app/controllers/api/v1/verifications_controller.rb

module Api
  module V1
    class VerificationsController < ApplicationController
      skip_before_action :authenticate_user!
      skip_before_action :verify_authenticity_token
      
      # POST /api/v1/android_install
      # Called from Android app with Install Referrer data
      def android_install
        unless valid_android_request?
          render json: { success: false, error: "Invalid request" }, status: :unauthorized
          return
        end
        
        user = User.find_by(id: params[:user_id])
        task = Task.find_by(id: params[:task_id], verification_type: 'android_install')
        
        unless user && task
          render json: { success: false, error: "User or task not found" }, status: :not_found
          return
        end
        
        # Create or update install event
        install_event = AndroidInstallEvent.find_or_initialize_by(
          user: user,
          task: task
        )
        
        install_event.assign_attributes(
          install_referrer: params[:install_referrer],
          package_name: params[:package_name] || task.android_package_name,
          click_timestamp: parse_timestamp(params[:click_timestamp]),
          install_timestamp: parse_timestamp(params[:install_timestamp]),
          referrer_data: params[:referrer_data] || {},
          ip_address: request.remote_ip,
          device_id: params[:device_id]
        )
        
        # Verify if referrer is valid
        if install_event.from_our_campaign?
          install_event.status = 'verified'
          install_event.verified_at = Time.current
        end
        
        install_event.save!
        
        # Create task completion and auto-verify if verified
        if install_event.verified?
          task_completion = TaskCompletion.create!(
            user: user,
            task: task,
            status: 'pending',
            completed_at: Time.current,
            ip_address: request.remote_ip,
            install_event_id: install_event.id,
            verification_method: 'android_install'
          )
          
          AutoVerificationService.new(task_completion).call
          
          render json: { 
            success: true, 
            verified: true,
            points_awarded: task_completion.points_awarded
          }
        else
          render json: { success: true, verified: false, message: "Install recorded, pending verification" }
        end
      end
      
      # POST /api/v1/video_complete
      def video_complete
        user = authenticate_user_from_token
        
        unless user
          render json: { success: false, error: "Unauthorized" }, status: :unauthorized
          return
        end
        
        task = Task.find_by(id: params[:task_id], verification_type: 'auto_video')
        
        unless task
          render json: { success: false, error: "Task not found" }, status: :not_found
          return
        end
        
        service = VideoVerificationService.new(user, task, ip_address: request.remote_ip)
        result = service.complete_session(
          params[:session_token],
          watch_duration: params[:watch_duration].to_i
        )
        
        render json: result
      end
      
      # POST /api/v1/video_heartbeat
      def video_heartbeat
        user = authenticate_user_from_token
        
        unless user
          render json: { success: false, error: "Unauthorized" }, status: :unauthorized
          return
        end
        
        service = VideoVerificationService.new(user, nil)
        result = service.heartbeat(params[:session_token])
        
        render json: result
      end
      
      private
      
      def valid_android_request?
        # Verify API key or signature
        params[:api_key] == Rails.application.config.android_api_key
      end
      
      def authenticate_user_from_token
        token = request.headers['Authorization']&.gsub('Bearer ', '')
        return nil unless token
        
        # Find user by valid token (implement based on your auth system)
        User.joins(:user_sessions).find_by(user_sessions: { session_id: token })
      end
      
      def parse_timestamp(timestamp)
        return nil unless timestamp
        
        Time.at(timestamp.to_i / 1000) # Convert from milliseconds
      rescue
        nil
      end
    end
  end
end
```

### 4.4 Earner Video Tasks Controller

```ruby
# app/controllers/earner/video_tasks_controller.rb

module Earner
  class VideoTasksController < ApplicationController
    before_action :authenticate_user!
    before_action :set_task
    
    # POST /earner/tasks/:id/start_video
    def start_video
      service = VideoVerificationService.new(
        current_user, 
        @task, 
        ip_address: request.remote_ip,
        device_fingerprint: params[:fingerprint]
      )
      
      result = service.start_session
      
      if result[:success]
        render json: {
          success: true,
          session_token: result[:session_token],
          video_url: @task.video_embed_url,
          video_duration: @task.video_duration
        }
      else
        render json: result, status: :unprocessable_entity
      end
    end
    
    # POST /earner/tasks/:id/complete_video
    def complete_video
      service = VideoVerificationService.new(
        current_user,
        @task,
        ip_address: request.remote_ip
      )
      
      result = service.complete_session(
        params[:session_token],
        watch_duration: params[:watch_duration].to_i
      )
      
      if result[:success]
        render json: {
          success: true,
          points_awarded: result[:points_awarded],
          message: "Congratulations! You earned #{@task.reward_points} points!"
        }
      else
        render json: result, status: :unprocessable_entity
      end
    end
    
    private
    
    def set_task
      @task = Task.find(params[:task_id] || params[:id])
    end
  end
end
```

---

## 📱 Phase 5: Frontend (JavaScript)

### 5.1 Video Player Controller (Stimulus)

```javascript
// app/javascript/controllers/video_player_controller.js

import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["overlay", "timer", "closeBtn", "videoContainer"]
  static values = {
    taskId: Number,
    videoUrl: String,
    videoDuration: Number,
    startUrl: String,
    completeUrl: String,
    heartbeatUrl: String
  }
  
  connect() {
    this.sessionToken = null
    this.watchDuration = 0
    this.heartbeatInterval = null
    this.player = null
    this.videoEnded = false
  }
  
  disconnect() {
    this.stopHeartbeat()
    if (this.player && this.player.destroy) {
      this.player.destroy()
    }
  }
  
  // Open video popup
  async open(event) {
    event.preventDefault()
    
    // Start session
    const response = await this.startSession()
    
    if (!response.success) {
      this.showError(response.errors?.join(", ") || "Failed to start video session")
      return
    }
    
    this.sessionToken = response.session_token
    this.watchDuration = 0
    
    // Show overlay
    this.overlayTarget.classList.remove("hidden")
    document.body.style.overflow = "hidden"
    
    // Initialize YouTube player
    this.initYouTubePlayer()
    
    // Start heartbeat
    this.startHeartbeat()
    
    // Disable close button initially
    this.closeBtnTarget.classList.add("disabled")
    this.closeBtnTarget.textContent = `Wait ${this.videoDurationValue}s`
  }
  
  // Start video session
  async startSession() {
    try {
      const response = await fetch(this.startUrlValue, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-CSRF-Token": document.querySelector("[name='csrf-token']").content
        }
      })
      
      return await response.json()
    } catch (error) {
      console.error("Failed to start session:", error)
      return { success: false, errors: ["Network error"] }
    }
  }
  
  // Initialize YouTube IFrame API
  initYouTubePlayer() {
    // Load YouTube IFrame API if not loaded
    if (!window.YT) {
      const tag = document.createElement("script")
      tag.src = "https://www.youtube.com/iframe_api"
      const firstScriptTag = document.getElementsByTagName("script")[0]
      firstScriptTag.parentNode.insertBefore(tag, firstScriptTag)
      
      window.onYouTubeIframeAPIReady = () => this.createPlayer()
    } else {
      this.createPlayer()
    }
  }
  
  createPlayer() {
    const videoId = this.extractVideoId(this.videoUrlValue)
    
    this.player = new YT.Player(this.videoContainerTarget, {
      videoId: videoId,
      playerVars: {
        autoplay: 1,
        controls: 0,
        modestbranding: 1,
        rel: 0,
        disablekb: 1,
        fs: 0,  // Disable fullscreen
        iv_load_policy: 3,  // Disable annotations
        playsinline: 1
      },
      events: {
        onReady: this.onPlayerReady.bind(this),
        onStateChange: this.onPlayerStateChange.bind(this),
        onError: this.onPlayerError.bind(this)
      }
    })
  }
  
  extractVideoId(url) {
    const regex = /(?:youtube\.com\/embed\/|youtube\.com\/watch\?v=|youtu\.be\/)([^&\?]+)/
    const match = url.match(regex)
    return match ? match[1] : url
  }
  
  onPlayerReady(event) {
    event.target.playVideo()
    
    // Start timer
    this.startTimer()
  }
  
  onPlayerStateChange(event) {
    if (event.data === YT.PlayerState.ENDED) {
      this.onVideoEnd()
    }
    
    // Prevent pausing - auto resume
    if (event.data === YT.PlayerState.PAUSED) {
      event.target.playVideo()
    }
  }
  
  onPlayerError(event) {
    console.error("YouTube player error:", event.data)
    this.showError("Video failed to load. Please try again.")
    this.close()
  }
  
  startTimer() {
    this.timerInterval = setInterval(() => {
      if (this.player && this.player.getCurrentTime) {
        const currentTime = this.player.getCurrentTime()
        this.watchDuration = Math.floor(currentTime)
        
        const remaining = Math.max(0, this.videoDurationValue - this.watchDuration)
        
        if (remaining > 0) {
          this.closeBtnTarget.textContent = `Wait ${remaining}s`
        }
      }
    }, 1000)
  }
  
  // Heartbeat to track watching
  startHeartbeat() {
    this.heartbeatInterval = setInterval(async () => {
      if (this.sessionToken && !this.videoEnded) {
        try {
          await fetch(this.heartbeatUrlValue, {
            method: "POST",
            headers: {
              "Content-Type": "application/json",
              "X-CSRF-Token": document.querySelector("[name='csrf-token']").content
            },
            body: JSON.stringify({ session_token: this.sessionToken })
          })
        } catch (error) {
          console.error("Heartbeat failed:", error)
        }
      }
    }, 5000) // Every 5 seconds
  }
  
  stopHeartbeat() {
    if (this.heartbeatInterval) {
      clearInterval(this.heartbeatInterval)
    }
    if (this.timerInterval) {
      clearInterval(this.timerInterval)
    }
  }
  
  // Video ended
  async onVideoEnd() {
    this.videoEnded = true
    this.stopHeartbeat()
    
    // Complete the session
    try {
      const response = await fetch(this.completeUrlValue, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-CSRF-Token": document.querySelector("[name='csrf-token']").content
        },
        body: JSON.stringify({
          session_token: this.sessionToken,
          watch_duration: this.watchDuration
        })
      })
      
      const data = await response.json()
      
      if (data.success) {
        this.showSuccess(data.message || "Points earned!")
        this.enableClose()
      } else {
        this.showError(data.errors?.join(", ") || "Verification failed")
        this.enableClose()
      }
    } catch (error) {
      console.error("Failed to complete session:", error)
      this.showError("Network error. Please try again.")
      this.enableClose()
    }
  }
  
  enableClose() {
    this.closeBtnTarget.classList.remove("disabled")
    this.closeBtnTarget.textContent = "Close"
  }
  
  // Close popup
  close(event) {
    if (this.closeBtnTarget.classList.contains("disabled")) {
      event.preventDefault()
      return
    }
    
    this.overlayTarget.classList.add("hidden")
    document.body.style.overflow = ""
    
    if (this.player && this.player.destroy) {
      this.player.destroy()
      this.player = null
    }
    
    // Reload page to show updated points
    if (this.videoEnded) {
      window.location.reload()
    }
  }
  
  // Prevent right-click
  preventContextMenu(event) {
    event.preventDefault()
  }
  
  // Prevent keyboard shortcuts
  preventShortcuts(event) {
    // Prevent ESC, F11, etc
    if (event.key === "Escape" || event.key === "F11") {
      event.preventDefault()
    }
  }
  
  showSuccess(message) {
    // Show success notification
    const event = new CustomEvent("notification", { 
      detail: { type: "success", message: message }
    })
    window.dispatchEvent(event)
  }
  
  showError(message) {
    const event = new CustomEvent("notification", { 
      detail: { type: "error", message: message }
    })
    window.dispatchEvent(event)
  }
}
```

### 5.2 Video Popup View

```erb
<!-- app/views/shared/_video_popup.html.erb -->

<div data-controller="video-player"
     data-video-player-task-id-value="<%= task.id %>"
     data-video-player-video-url-value="<%= task.video_embed_url %>"
     data-video-player-video-duration-value="<%= task.video_duration %>"
     data-video-player-start-url-value="<%= start_video_earner_task_path(task) %>"
     data-video-player-complete-url-value="<%= complete_video_earner_task_path(task) %>"
     data-video-player-heartbeat-url-value="<%= "/api/v1/video_heartbeat" %>">
  
  <!-- Video Trigger Button -->
  <button data-action="click->video-player#open"
          class="bg-red-600 hover:bg-red-700 text-white px-6 py-3 rounded-lg flex items-center gap-2">
    <svg class="w-5 h-5" fill="currentColor" viewBox="0 0 24 24">
      <path d="M8 5v14l11-7z"/>
    </svg>
    Watch Video to Earn <%= task.reward_points %> Points
  </button>
  
  <!-- Video Overlay -->
  <div data-video-player-target="overlay"
       class="fixed inset-0 bg-black bg-opacity-95 z-50 hidden flex items-center justify-center"
       data-action="contextmenu->video-player#preventContextMenu keydown->video-player#preventShortcuts"
       style="-webkit-user-select: none; -moz-user-select: none; -ms-user-select: none; user-select: none;">
    
    <!-- Video Container -->
    <div class="relative w-full max-w-md aspect-[9/16] bg-black">
      <div data-video-player-target="videoContainer" 
           class="w-full h-full"></div>
      
      <!-- Timer Badge -->
      <div class="absolute top-4 left-4 bg-red-600 text-white px-3 py-1 rounded-full text-sm font-medium">
        <span data-video-player-target="timer">0:00</span> / <%= task.video_duration %>s
      </div>
    </div>
    
    <!-- Close Button -->
    <button data-video-player-target="closeBtn"
            data-action="click->video-player#close"
            class="absolute top-4 right-4 bg-gray-800 hover:bg-gray-700 disabled:bg-gray-600 disabled:cursor-not-allowed text-white px-4 py-2 rounded-lg transition-colors">
      Wait <%= task.video_duration %>s
    </button>
    
    <!-- Warning Message -->
    <div class="absolute bottom-4 text-gray-400 text-sm text-center">
      <p>⚠️ Do not close this window until video ends</p>
      <p>Your progress will be lost if you close early</p>
    </div>
  </div>
</div>
```

---

## 🔔 Phase 6: Background Jobs

### 6.1 Advertiser Notification Job

```ruby
# app/jobs/advertiser_notification_job.rb

class AdvertiserNotificationJob < ApplicationJob
  queue_as :notifications
  
  def perform(advertiser_id:, event_type:, data:)
    advertiser = User.find_by(id: advertiser_id)
    return unless advertiser
    
    # Create in-app notification
    Notification.create!(
      user: advertiser,
      title: notification_title(event_type, data),
      message: notification_message(event_type, data),
      notification_type: event_type,
      data: data
    )
    
    # Send email notification (if enabled)
    if advertiser.user_preference&.email_notifications?
      TaskNotificationMailer.with(
        advertiser: advertiser,
        event_type: event_type,
        data: data
      ).task_completed_email.deliver_later
    end
    
    # Broadcast via ActionCable (for real-time updates)
    AdvertiserDashboardBroadcastJob.perform_later(
      advertiser.id,
      :task_completion,
      data
    )
  end
  
  private
  
  def notification_title(event_type, data)
    case event_type
    when 'task_completed'
      "Task Completed: #{data[:task_title]}"
    when 'campaign_approved'
      "Campaign Approved: #{data[:campaign_title]}"
    else
      "New Update"
    end
  end
  
  def notification_message(event_type, data)
    case event_type
    when 'task_completed'
      "User completed your task. #{data[:points_awarded]} points awarded."
    else
      "Check your dashboard for details."
    end
  end
end
```

### 6.2 Token Cleanup Job

```ruby
# app/jobs/token_cleanup_job.rb

class TokenCleanupJob < ApplicationJob
  queue_as :low_priority
  
  def perform
    # Expire old tokens
    expired_tokens = TaskVerificationToken
      .where(status: ['pending', 'clicked'])
      .where('expires_at < ?', Time.current)
    
    expired_count = expired_tokens.update_all(status: 'expired')
    
    Rails.logger.info("Expired #{expired_count} verification tokens")
    
    # Clean up old expired tokens (older than 30 days)
    old_tokens = TaskVerificationToken
      .where(status: 'expired')
      .where('expires_at < ?', 30.days.ago)
    
    deleted_count = old_tokens.delete_all
    
    Rails.logger.info("Deleted #{deleted_count} old expired tokens")
  end
end
```

---

## 🛡️ Phase 7: Fraud Prevention

### 7.1 Rack::Attack Configuration

```ruby
# config/initializers/rack_attack.rb - Add these rules

Rack::Attack.throttle("verification_api/ip", limit: 10, period: 1.minute) do |req|
  if req.path.start_with?("/api/v1/") && req.post?
    req.ip
  end
end

Rack::Attack.throttle("tracking_redirects/ip", limit: 20, period: 1.hour) do |req|
  if req.path.start_with?("/r/")
    req.ip
  end
end
```

### 7.2 Device Fingerprinting (JavaScript)

```javascript
// app/javascript/fingerprint.js

export async function generateFingerprint() {
  const components = []
  
  // Screen info
  components.push(screen.width, screen.height, screen.colorDepth)
  
  // Timezone
  components.push(Intl.DateTimeFormat().resolvedOptions().timeZone)
  
  // User Agent
  components.push(navigator.userAgent)
  
  // Language
  components.push(navigator.language)
  
  // Platform
  components.push(navigator.platform)
  
  // Canvas fingerprint
  const canvas = document.createElement('canvas')
  const ctx = canvas.getContext('2d')
  ctx.textBaseline = 'top'
  ctx.font = '14px Arial'
  ctx.fillText('fingerprint', 2, 2)
  components.push(canvas.toDataURL())
  
  // Generate hash
  const fingerprint = components.join('|')
  const hash = await crypto.subtle.digest(
    'SHA-256',
    new TextEncoder().encode(fingerprint)
  )
  
  return Array.from(new Uint8Array(hash))
    .map(b => b.toString(16).padStart(2, '0'))
    .join('')
}
```

---

## 📁 File Structure Summary

### New Files to Create:

```
db/migrate/
├── 20260225100000_add_verification_fields_to_tasks.rb
├── 20260225100100_create_task_verification_tokens.rb
├── 20260225100200_create_android_install_events.rb
├── 20260225100300_create_video_watch_sessions.rb
└── 20260225100400_add_auto_verification_to_task_completions.rb

app/models/
├── task_verification_token.rb
├── android_install_event.rb
├── video_watch_session.rb
└── concerns/
    └── auto_verifiable.rb

app/services/
├── auto_verification_service.rb
├── video_verification_service.rb
└── website_click_verification_service.rb

app/controllers/
├── redirects_controller.rb
├── api/
│   └── v1/
│       └── verifications_controller.rb
└── earner/
    └── video_tasks_controller.rb

app/javascript/controllers/
└── video_player_controller.js

app/javascript/
└── fingerprint.js

app/jobs/
├── advertiser_notification_job.rb
└── token_cleanup_job.rb

app/views/shared/
└── _video_popup.html.erb
```

### Files to Modify:

```
config/routes.rb          - Add new routes
app/models/task.rb        - Add verification methods
app/models/task_completion.rb - Add auto-verification callbacks
config/initializers/rack_attack.rb - Add rate limiting rules
config/recurring.yml      - Add token cleanup job schedule
```

---

## ⏱️ Implementation Timeline

| Phase | Description | Estimated Time |
|-------|-------------|----------------|
| 1 | Database Migrations | 30 minutes |
| 2 | Models & Concerns | 1 hour |
| 3 | Services | 2 hours |
| 4 | Controllers & Routes | 1.5 hours |
| 5 | Frontend JavaScript | 2 hours |
| 6 | Background Jobs | 45 minutes |
| 7 | Fraud Prevention | 30 minutes |
| 8 | Testing & Integration | 1.5 hours |
| **Total** | | **~9.5 hours** |

---

## ✅ Testing Checklist

### Video Verification Tests:
- [ ] Video session starts correctly
- [ ] YouTube iframe loads and plays
- [ ] Heartbeat updates watch duration
- [ ] Video completion triggers verification
- [ ] Points are credited after completion
- [ ] Advertiser receives notification
- [ ] Cannot close popup before completion
- [ ] Cannot skip video
- [ ] Watch percentage calculated correctly

### Website Click Tests:
- [ ] Tracking link generated correctly
- [ ] Click tracked with IP/UA
- [ ] Redirect to target URL works
- [ ] Token expires after configured time
- [ ] Points credited on click
- [ ] Duplicate IP detection works
- [ ] Cannot reuse same token

### Android Install Tests:
- [ ] Install referrer captured
- [ ] Referrer validated against campaign
- [ ] Points credited on valid install
- [ ] Multiple installs not counted
- [ ] Advertiser notified

---

## 🔐 Security Considerations

1. **API Authentication**: All API endpoints require authentication via JWT or API key
2. **Rate Limiting**: Implemented via Rack::Attack
3. **Token Security**: 32-byte URL-safe random tokens
4. **IP Tracking**: For fraud detection
5. **Device Fingerprinting**: Additional fraud prevention layer
6. **HTTPS Only**: All endpoints served over HTTPS
7. **Input Validation**: All inputs validated and sanitized

---

*Document created: February 25, 2026*
*Last updated: February 25, 2026*