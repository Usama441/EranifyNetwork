# YouTube Video Auto-Verification System - Complete Implementation Plan

## 📋 Overview

This document outlines the complete implementation plan for YouTube video auto-verification in Earnyfy. The system automatically detects video duration via YouTube API, categorizes videos, calculates rewards, and verifies user watch completion.

---

## 🎯 Goals

1. **Auto-detect video duration** from YouTube URL using YouTube Data API
2. **Categorize videos** into types (Shorts, Short, Medium, Long, Extra Long)
3. **Calculate reward points** based on video duration
4. **Verify user watched** minimum required percentage
5. **Auto-approve tasks** when verification completes
6. **Prevent fraud** with seeking detection, speed checks, and server validation

---

## 📊 Video Categories & Reward Structure

| Video Type | Duration | Min Watch % | Points Range | Heartbeat Interval | Verification Mode |
|------------|----------|-------------|--------------|-------------------|-------------------|
| **Shorts** | 0-60 sec | 100% | 5-15 points | ❌ None | Popup (Force Watch) |
| **Short Video** | 1-5 min (61-300 sec) | 80% | 15-30 points | 10 sec | Popup with Progress |
| **Medium Video** | 5-15 min (301-900 sec) | 80% | 30-50 points | 15 sec | Popup with Progress |
| **Long Video** | 15-35 min (901-2100 sec) | 80% | 50-80 points | 15 sec | Popup with Progress |
| **Extra Long** | 35+ min (2100+ sec) | 80% | 80-150 points | 15 sec | Redirect or Popup |

---

## ⚠️ Critical Fixes Applied

### 0️⃣ Extra Long Video Chunking & Checkpoints (>35 min)

**❌ BEFORE:** User watches 40 min video → Network disconnects at 38 min → All progress lost

**✅ AFTER:** Periodic checkpoint saves allow resume from last checkpoint:

| Video Type | Checkpoint Interval | Max Checkpoints | Resume Window |
|------------|-------------------|-----------------|---------------|
| Long (15-35 min) | 5 minutes | 3 | 24 hours |
| Extra Long (>35 min) | 5 minutes | 5 | 48 hours |

**Migration Required:**
```ruby
add_column :video_watch_sessions, :checkpoint_data, :jsonb, default: {}
add_column :video_watch_sessions, :last_checkpoint_at, :datetime
add_column :video_watch_sessions, :checkpoint_count, :integer, default: 0
```

**Checkpoint Logic:**
```ruby
# In VideoWatchSession model
CHECKPOINT_INTERVAL = 300 # 5 minutes in seconds
MAX_CHECKPOINTS = 5

def save_checkpoint!(current_time, progress_data)
  return false if checkpoint_count >= MAX_CHECKPOINTS
  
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

def restore_from_checkpoint
  return nil unless checkpoint_data.present?
  
  {
    resume_time: checkpoint_data['last_time'],
    progress: checkpoint_data['progress_percentage'],
    was_interrupted: true
  }
end
```

**JavaScript Checkpoint Integration:**
```javascript
// In video_modal_controller.js
CHECKPOINT_INTERVAL = 300000; // 5 minutes

startCheckpointSystem() {
  if (this.videoTypeValue !== 'long' && this.videoTypeValue !== 'extra_long') return;
  
  this.checkpointInterval = setInterval(() => {
    if (this.watchDuration > 0 && !this.completed) {
      this.saveCheckpoint();
    }
  }, this.CHECKPOINT_INTERVAL);
}

async saveCheckpoint() {
  try {
    await fetch('/api/video_sessions/checkpoint', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': this.getCSRFToken()
      },
      body: JSON.stringify({
        session_token: this.sessionToken,
        current_time: this.watchDuration,
        progress_data: {
          percentage: (this.watchDuration / this.videoDurationValue) * 100,
          heartbeat_count: this.heartbeatCount
        }
      })
    });
  } catch (error) {
    console.error('Checkpoint save failed:', error);
  }
}
```

**User Experience:**
- If session interrupted, user sees: "Resume from 12:34?" 
- Progress bar shows checkpoint position
- Points only awarded on full completion

### 1️⃣ Single Source of Truth for Video Duration

**❌ BEFORE (Problematic):**
```ruby
# Dual source - dangerous!
def video_duration_seconds
  metadata&.dig('video_duration') || video_duration
end
```

**✅ AFTER (Fixed):**
```ruby
# Single source - video_duration column only
def video_duration_seconds
  video_duration
end
```

**Rule:** Use `video_duration` column ONLY. No metadata duplication.

---

### 2️⃣ Optimized Heartbeat Intervals

**❌ BEFORE:** Every 5 seconds = Server flood with 1000 users

**✅ AFTER:** Dynamic intervals based on video type:

| Video Type | Heartbeat Interval | Reason |
|------------|-------------------|--------|
| Shorts | ❌ None | Too short, complete on finish |
| Short | 10 seconds | Balance accuracy & load |
| Medium/Long/Extra Long | 15 seconds | Reduce server load |

```javascript
getHeartbeatInterval() {
  switch(this.videoTypeValue) {
    case 'shorts': return null;  // No heartbeat for shorts
    case 'short': return 10000;   // 10 seconds
    case 'medium':
    case 'long':
    case 'extra_long': return 15000; // 15 seconds
    default: return 15000;
  }
}
```

---

### 3️⃣ Completion Logic Fix for Shorts

**❌ BEFORE:** Complete only on `ENDED` event → Last 1 sec skip = No reward

**✅ AFTER:** Complete on percentage reached:

```javascript
updateProgress() {
  const percentage = (this.watchDuration / this.videoDurationValue) * 100;
  const requiredPercentage = this.minWatchPercentageValue;
  
  // Complete when percentage reached (NOT dependent on ENDED event)
  if (percentage >= requiredPercentage && !this.completed) {
    this.completed = true;
    this.completeSession();
  }
}
```

---

### 4️⃣ Server-Side Validation with Bounds Checking

**❌ BEFORE:** Trust client watchDuration

**✅ AFTER:** Server recalculates and validates:

```ruby
def valid_watch_duration?(reported_duration)
  return false if reported_duration.negative?
  return false if reported_duration > @task.video_duration
  
  # Clamp to valid range
  actual_duration = [[reported_duration, 0].max, @task.video_duration].min
  
  # Check against required
  actual_duration >= @task.required_watch_seconds
end
```

---

### 5️⃣ Seeking Cheat Protection

**JavaScript Detection:**
```javascript
let lastTime = 0;
let seekCount = 0;
const MAX_SEEKS = 3;

startSeekDetection() {
  this.seekInterval = setInterval(() => {
    if (!this.player) return;
    
    const currentTime = this.player.getCurrentTime();
    
    // Detect forward jump > 3 seconds (seeking)
    if (currentTime - this.lastTime > 3) {
      this.seekCount++;
      
      if (this.seekCount > MAX_SEEKS) {
        this.flagSeekingViolation();
        return;
      }
      
      // Report to server
      this.reportSeek();
    }
    
    this.lastTime = currentTime;
  }, 1000);
}

flagSeekingViolation() {
  this.abandonSession();
  this.showError('Too many seeks detected. Task failed.');
}
```

---

### 6️⃣ Playback Speed Cheat Protection

**JavaScript Check:**
```javascript
checkPlaybackSpeed() {
  if (!this.player) return;
  
  const rate = this.player.getPlaybackRate();
  
  if (rate !== 1) {
    this.player.setPlaybackRate(1); // Force normal speed
    this.showWarning('Playback speed must be normal (1x)');
  }
}

// Check every 5 seconds
setInterval(() => this.checkPlaybackSpeed(), 5000);
```

---

### 7️⃣ Tab Visibility & Multiple Tab Prevention

```javascript
setupVisibilityDetection() {
  this.visibilityHandler = () => {
    if (document.hidden) {
      // User switched tab - pause tracking
      this.isWatching = false;
      this.showWarning('Stay on this tab to earn points');
    } else {
      // User returned - resume tracking
      this.isWatching = true;
    }
  };
  
  document.addEventListener('visibilitychange', this.visibilityHandler);
}
```

**Server Check:**
```ruby
# Only one active session per user per task
def active_session_exists?
  VideoWatchSession.active_session_for?(@user, @task)
end
```

---

### 8️⃣ Pre-computed Required Watch Seconds

**Migration Required:**
```ruby
add_column :tasks, :required_watch_seconds, :integer, default: 0
add_column :tasks, :min_watch_percentage, :integer, default: 80
```

**Task Model Callback:**
```ruby
before_save :cache_video_metrics, if: :should_cache_video_metrics?

def cache_video_metrics
  self.min_watch_percentage = video_type == 'shorts' ? 100 : 80
  self.required_watch_seconds = (video_duration * min_watch_percentage / 100.0).ceil
end
```

**Benefit:** No runtime calculation. Faster queries.

---

### 9️⃣ Cache Strategy for YouTube API

```ruby
# Success cache: 24 hours
Rails.cache.fetch("youtube_video_#{video_id}", expires_in: 24.hours)

# Error cache: 5 minutes (prevent API spam)
Rails.cache.fetch("youtube_video_error_#{video_id}", expires_in: 5.minutes)
```

---

### 🔟 Edge Cases in Video Fetching with Retry Logic

**Problem:** Private, unlisted, deleted, or age-restricted videos may fail API calls, leaving advertisers without clear feedback.

**✅ AFTER:** Comprehensive error handling with retry logic and user-friendly messages:

```ruby
# In PlatformPreviewService
class PlatformPreviewService
  MAX_RETRIES = 3
  RETRY_DELAY = 1.second
  
  # Video error types and messages
  VIDEO_ERROR_TYPES = {
    private: {
      code: 'PRIVATE_VIDEO',
      message: 'This video is private and cannot be used for campaigns',
      advertiser_hint: 'Please make the video public or choose a different video'
    },
    unlisted: {
      code: 'UNLISTED_VIDEO',
      message: 'This video is unlisted - it can be used but may have limited reach',
      advertiser_hint: 'Unlisted videos work but public videos get more engagement'
    },
    deleted: {
      code: 'VIDEO_DELETED',
      message: 'This video has been deleted or does not exist',
      advertiser_hint: 'Please check the URL or choose a different video'
    },
    age_restricted: {
      code: 'AGE_RESTRICTED',
      message: 'This video is age-restricted and cannot be used',
      advertiser_hint: 'Age-restricted content is not allowed for campaigns'
    },
    quota_exceeded: {
      code: 'API_QUOTA_EXCEEDED',
      message: 'Unable to verify video at this time. Please try again later',
      advertiser_hint: 'Our system is experiencing high demand. Please wait a few minutes.'
    },
    forbidden: {
      code: 'ACCESS_FORBIDDEN',
      message: 'Access to this video is restricted',
      advertiser_hint: 'This video cannot be used for campaigns'
    }
  }.freeze

  def self.fetch_youtube_video_data_with_retry(video_id, retry_count = 0)
    # Check cache first
    cached = Rails.cache.read("youtube_video_#{video_id}")
    return cached if cached.present?
    
    # Check error cache
    cached_error = Rails.cache.read("youtube_video_error_#{video_id}")
    return cached_error if cached_error.present?
    
    begin
      video = Yt::Video.new(id: video_id)
      
      # Check video status
      case video.status&.privacy_status
      when 'private'
        return error_response(:private)
      when 'unlisted'
        # Allow unlisted but warn
        return build_video_response(video, warning: VIDEO_ERROR_TYPES[:unlisted])
      end
      
      # Check if embeddable
      unless video.embeddable?
        return error_response(:forbidden, 'Video cannot be embedded')
      end
      
      # Success - cache and return
      build_video_response(video)
      
    rescue Yt::Errors::NoItems => e
      error_response(:deleted)
    rescue Yt::Errors::Forbidden => e
      error_response(:forbidden)
    rescue Yt::Errors::RequestError => e
      handle_api_error(video_id, e, retry_count)
    rescue => e
      handle_unexpected_error(video_id, e)
    end
  end

  private

  def self.handle_api_error(video_id, error, retry_count)
    # Check for quota exceeded
    if error.message&.include?('quotaExceeded') || error.message&.include?('dailyLimitExceeded')
      return error_response(:quota_exceeded)
    end
    
    # Retry logic for transient errors
    if retry_count < MAX_RETRIES
      sleep(RETRY_DELAY * (retry_count + 1))
      return fetch_youtube_video_data_with_retry(video_id, retry_count + 1)
    end
    
    # Max retries reached - cache error
    error_response(:unknown, "Failed to fetch video after #{MAX_RETRIES} attempts: #{error.message}")
  end

  def self.handle_unexpected_error(video_id, error)
    Rails.logger.error("YouTube API unexpected error for #{video_id}: #{error.message}")
    Rails.logger.error(error.backtrace&.first(10)&.join("\n"))
    
    # Cache error briefly to prevent spam
    result = { 
      success: false, 
      error: 'An unexpected error occurred',
      code: 'UNEXPECTED_ERROR',
      retryable: true
    }
    Rails.cache.write("youtube_video_error_#{video_id}", result, expires_in: 1.minute)
    result
  end

  def self.error_response(type, custom_message = nil)
    error_info = VIDEO_ERROR_TYPES[type] || VIDEO_ERROR_TYPES[:forbidden]
    
    {
      success: false,
      error: custom_message || error_info[:message],
      code: error_info[:code],
      advertiser_hint: error_info[:advertiser_hint],
      retryable: type == :quota_exceeded
    }
  end

  def self.build_video_response(video, warning: nil)
    duration_seconds = video.duration
    video_type = determine_video_type(duration_seconds)
    
    result = {
      success: true,
      video_id: video.id,
      title: video.title,
      description: video.description&.truncate(500),
      thumbnail_url: youtube_thumbnail(video.id),
      duration: duration_seconds,
      duration_formatted: format_duration(duration_seconds),
      video_type: video_type,
      min_watch_percentage: min_watch_percentage_for_type(video_type),
      required_watch_seconds: (duration_seconds * min_watch_percentage_for_type(video_type) / 100.0).ceil,
      suggested_points: suggested_points_for_video(video_type),
      embeddable: video.embeddable?,
      privacy_status: video.status&.privacy_status
    }
    
    # Add warning for unlisted videos
    result[:warning] = warning if warning.present?
    
    # Cache successful response
    Rails.cache.write("youtube_video_#{video.id}", result, expires_in: 24.hours)
    
    result
  end
end
```

**Advertiser UI Fallback:**
```erb
<!-- In campaign wizard video preview -->
<div id="video-error-display" class="hidden">
  <div class="bg-red-50 border border-red-200 rounded-lg p-4">
    <div class="flex items-start gap-3">
      <span class="text-red-500 text-xl">⚠️</span>
      <div>
        <h4 class="font-semibold text-red-800"><%= error_data[:error] %></h4>
        <p class="text-sm text-red-600 mt-1"><%= error_data[:advertiser_hint] %></p>
        <% if error_data[:retryable] %>
          <button class="mt-2 text-sm text-red-700 underline" onclick="retryVideoFetch()">
            Try Again
          </button>
        <% end %>
      </div>
    </div>
  </div>
</div>
```

**Validation in Task Creation:**
```ruby
# In Task model or service
def validate_youtube_video
  return unless platform == 'youtube' && url.present?
  
  video_id = PlatformPreviewService.extract_youtube_id(url)
  return errors.add(:url, 'Invalid YouTube URL') unless video_id
  
  data = PlatformPreviewService.fetch_youtube_video_data_with_retry(video_id)
  
  unless data[:success]
    errors.add(:url, data[:error])
    return
  end
  
  # Store video metadata
  self.video_duration = data[:duration]
  self.metadata = {
    'video_id' => data[:video_id],
    'video_title' => data[:title],
    'thumbnail_url' => data[:thumbnail_url],
    'privacy_status' => data[:privacy_status]
  }
end
```

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    ADVERTISER FLOW                              │
├─────────────────────────────────────────────────────────────────┤
│  1. Campaign Wizard → Platform Step                            │
│  2. User enters YouTube URL                                     │
│  3. System auto-fetches video data (via yt gem)                │
│  4. Display: Video Type, Duration, Suggested Points            │
│  5. Task saved with:                                            │
│     - video_duration (column) ← Single Source of Truth         │
│     - required_watch_seconds (column, cached)                  │
│     - min_watch_percentage (column, cached)                    │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                      EARNER FLOW                                │
├─────────────────────────────────────────────────────────────────┤
│  1. User clicks "Watch Video"                                   │
│  2. Check existing sessions (prevent multiple tabs)            │
│  3. Video opens in popup                                        │
│  4. Fraud checks running:                                      │
│     - Seeking detection (max 3 seeks)                          │
│     - Playback speed check (must be 1x)                        │
│     - Tab visibility check (must stay active)                  │
│  5. YouTube IFrame API tracks progress                         │
│  6. Dynamic heartbeat (10-15 sec based on type)                │
│  7. When min watch % reached → Complete session                │
│  8. Server validates: bounds check, seek check                 │
│  9. Points transferred to user wallet                          │
└─────────────────────────────────────────────────────────────────┘
```

---

## 📁 Files to Create/Modify

### Files List:

| File | Action | Description |
|------|--------|-------------|
| `Gemfile` | Modify | Add yt gem |
| `config/initializers/yt.rb` | Create | YouTube API config |
| `db/migrate/..._add_video_metrics_to_tasks.rb` | Create | Migration for cached fields |
| `app/services/platform_preview_service.rb` | Modify | Add YouTube API methods |
| `app/models/task.rb` | Modify | Add video methods + callback |
| `app/models/video_watch_session.rb` | Modify | Add seek tracking |
| `app/services/verification/video_verification_service.rb` | Modify | Add validation logic |
| `app/controllers/advertiser/campaign_wizard_controller.rb` | Modify | Add fetch_video_data |
| `app/controllers/api/verifications_controller.rb` | Modify | Add seek report endpoint |
| `config/routes.rb` | Modify | Add new routes |
| `app/views/earner/tasks/show.html.erb` | Modify | Add video popup |
| `app/javascript/controllers/video_modal_controller.js` | Create | New Stimulus controller |

---

## 🔧 Implementation Details

### Phase 1: Gem & Configuration

#### 1.1 Add yt Gem

**File:** `Gemfile`

```ruby
gem 'yt', '~> 0.34.0'
```

Run: `bundle install`

#### 1.2 YouTube API Initializer

**File:** `config/initializers/yt.rb`

```ruby
# frozen_string_literal: true

Yt.configure do |config|
  config.api_key = ENV.fetch('YOUTUBE_API_KEY', nil)
end
```

#### 1.3 Environment Variable

Add to `.env`:
```
YOUTUBE_API_KEY=your_api_key_here
```

Get API key from: https://console.cloud.google.com/apis/credentials

---

### Phase 2: Database Migration

**File:** `db/migrate/YYYYMMDDHHMMSS_add_video_metrics_to_tasks.rb`

```ruby
class AddVideoMetricsToTasks < ActiveRecord::Migration[7.2]
  def change
    # Add cached fields to tasks
    add_column :tasks, :required_watch_seconds, :integer, default: 0
    add_column :tasks, :min_watch_percentage, :integer, default: 80
    
    # Add seek tracking to video_watch_sessions
    add_column :video_watch_sessions, :seek_count, :integer, default: 0
    add_column :video_watch_sessions, :seek_flagged_at, :datetime
    add_column :video_watch_sessions, :resumed_at, :datetime
    
    # Index for faster session queries
    add_index :video_watch_sessions, [:user_id, :task_id, :status]
  end
end
```

Run: `rails db:migrate`

---

### Phase 3: PlatformPreviewService Updates

**File:** `app/services/platform_preview_service.rb`

```ruby
class PlatformPreviewService
  # Existing methods remain...

  # Fetch complete video data from YouTube
  def self.fetch_youtube_video_data(video_id)
    # Cache successful responses for 24 hours
    Rails.cache.fetch("youtube_video_#{video_id}", expires_in: 24.hours) do
      video = Yt::Video.new(id: video_id)
      
      duration_seconds = video.duration
      video_type = determine_video_type(duration_seconds)
      min_percentage = min_watch_percentage_for_type(video_type)
      required_seconds = (duration_seconds * min_percentage / 100.0).ceil
      
      {
        success: true,
        video_id: video_id,
        title: video.title,
        description: video.description&.truncate(500),
        thumbnail_url: youtube_thumbnail(video_id),
        duration: duration_seconds,
        duration_formatted: format_duration(duration_seconds),
        video_type: video_type,
        min_watch_percentage: min_percentage,
        required_watch_seconds: required_seconds,
        suggested_points: suggested_points_for_video(video_type)
      }
    rescue Yt::Errors::NoItems
      { success: false, error: 'Video not found' }
    rescue => e
      # Cache errors for 5 minutes to prevent API spam
      Rails.cache.fetch("youtube_video_error_#{video_id}", expires_in: 5.minutes) do
        { success: false, error: e.message }
      end
    end
  end

  # Determine video type based on duration
  def self.determine_video_type(duration_seconds)
    return 'shorts' if duration_seconds.nil?
    
    case duration_seconds
    when 0..60 then 'shorts'
    when 61..300 then 'short'
    when 301..900 then 'medium'
    when 901..2100 then 'long'
    else 'extra_long'
    end
  end

  # Get suggested points range for video type
  def self.suggested_points_for_video(video_type)
    case video_type
    when 'shorts' then { min: 5, max: 15, default: 10 }
    when 'short' then { min: 15, max: 30, default: 20 }
    when 'medium' then { min: 30, max: 50, default: 40 }
    when 'long' then { min: 50, max: 80, default: 60 }
    when 'extra_long' then { min: 80, max: 150, default: 100 }
    else { min: 10, max: 50, default: 20 }
    end
  end

  # Minimum watch percentage required
  def self.min_watch_percentage_for_type(video_type)
    video_type == 'shorts' ? 100 : 80
  end

  # Format duration for display
  def self.format_duration(seconds)
    return '0s' if seconds.nil? || seconds.zero?
    
    if seconds < 60
      "#{seconds}s"
    elsif seconds < 3600
      minutes = seconds / 60
      secs = seconds % 60
      secs > 0 ? "#{minutes}m #{secs}s" : "#{minutes}m"
    else
      hours = seconds / 3600
      minutes = (seconds % 3600) / 60
      "#{hours}h #{minutes}m"
    end
  end
end
```

---

### Phase 4: Task Model Updates

**File:** `app/models/task.rb`

Add to existing model:

```ruby
class Task < ApplicationRecord
  # ... existing code ...
  
  # Video type constants
  VIDEO_TYPES = %w[shorts short medium long extra_long].freeze
  
  # Callback to cache video metrics on save
  before_save :cache_video_metrics, if: :should_cache_video_metrics?
  
  # Get video type based on duration (computed)
  def video_type
    return nil unless video_duration.present? && video_duration > 0
    PlatformPreviewService.determine_video_type(video_duration)
  end
  
  # Get video duration in seconds (SINGLE SOURCE OF TRUTH)
  def video_duration_seconds
    video_duration || 0
  end
  
  # Check if video task is properly configured
  def valid_video_task?
    return false unless verification_type == 'auto_video'
    return false unless url.present?
    return false unless video_duration.present? && video_duration > 0
    true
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
    case video_type
    when 'shorts' then nil  # No heartbeat
    when 'short' then 10000  # 10 seconds
    else 15000  # 15 seconds
    end
  end
  
  # Formatted required watch time for display
  def required_watch_time_display
    PlatformPreviewService.format_duration(required_watch_seconds)
  end
  
  private
  
  def should_cache_video_metrics?
    video_duration.present? && 
    (video_duration_changed? || min_watch_percentage.nil? || required_watch_seconds.nil?)
  end
  
  def cache_video_metrics
    self.min_watch_percentage = PlatformPreviewService.min_watch_percentage_for_type(video_type)
    self.required_watch_seconds = (video_duration * min_watch_percentage / 100.0).ceil
  end
end
```

---

### Phase 5: VideoWatchSession Model Updates

**File:** `app/models/video_watch_session.rb`

```ruby
class VideoWatchSession < ApplicationRecord
  MAX_SEEKS = 3
  
  belongs_to :user
  belongs_to :task
  
  # Validations
  validates :session_token, presence: true, uniqueness: true
  validates :status, presence: true
  
  # Scopes
  scope :active, -> { where(status: 'started').where('started_at > ?', 2.hours.ago) }
  scope :for_user_task, ->(user, task) { where(user: user, task: task) }
  
  # Check for existing active session (prevents multiple tabs)
  def self.active_session_for?(user, task)
    active.for_user_task(user, task).exists?
  end
  
  # Get or create session (allows resume)
  def self.get_or_create(user, task, params = {})
    existing = active.for_user_task(user, task).order(created_at: :desc).first
    
    if existing
      existing.update!(resumed_at: Time.current)
      return existing
    end
    
    create!(
      user: user,
      task: task,
      video_id: task.metadata&.dig('video_id'),
      video_platform: 'youtube',
      video_duration: task.video_duration,
      started_at: Time.current,
      ip_address: params[:ip_address],
      device_fingerprint: params[:device_fingerprint],
      status: 'started'
    )
  end
  
  # Seek detection methods
  def flag_seek!
    increment!(:seek_count)
    update!(seek_flagged_at: Time.current) if seek_count >= MAX_SEEKS
  end
  
  def seek_violation?
    seek_count >= MAX_SEEKS
  end
  
  # Session status methods
  def expired?
    started_at < 2.hours.ago
  end
  
  def complete!(actual_duration:)
    update!(
      status: 'completed',
      completed_at: Time.current,
      watch_duration: actual_duration
    )
    calculate_watch_percentage!
  end
  
  def abandon!
    update!(status: 'abandoned', abandoned_at: Time.current)
  end
  
  def calculate_watch_percentage!
    return unless video_duration.present? && video_duration > 0
    update!(watch_percentage: (watch_duration.to_f / video_duration * 100).round(2))
  end
end
```

---

### Phase 6: VideoVerificationService Updates

**File:** `app/services/verification/video_verification_service.rb`

```ruby
module Verification
  class VideoVerificationService
    MAX_SEEKS = 3
    
    attr_reader :errors

    def initialize(user, task, params = {})
      @user = user
      @task = task
      @params = params
      @errors = []
    end

    # Start watching video - creates a new session
    def start_session
      return invalid_task_error unless @task.auto_video?
      return already_completed_error if already_completed?
      return invalid_video_error unless @task.valid_video_task?
      return multiple_sessions_error if active_session_exists?
      
      session = VideoWatchSession.get_or_create(@user, @task, {
        ip_address: @params[:ip_address],
        device_fingerprint: @params[:device_fingerprint]
      })

      { 
        success: true, 
        session_token: session.session_token,
        resumed: session.resumed_at.present?,
        heartbeat_interval: @task.heartbeat_interval_ms,
        required_seconds: @task.required_watch_seconds,
        video_duration: @task.video_duration
      }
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
      return session_expired_error if @session.expired?
      return seek_violation_error if @session.seek_violation?
      
      # Validate and clamp duration
      return invalid_watch_duration if watch_duration.negative?
      
      actual_duration = clamp_duration(watch_duration)
      return invalid_watch_duration unless valid_watch_duration?(actual_duration)

      ActiveRecord::Base.transaction do
        @session.complete!(actual_duration: actual_duration)

        task_completion = TaskCompletion.create!(
          user: @user,
          task: @task,
          status: 'approved',
          completed_at: Time.current,
          ip_address: @params[:ip_address],
          video_session_id: @session.id,
          verification_method: 'auto_video',
          points_awarded: @task.reward_points
        )

        transfer_points(task_completion)

        { success: true, points_awarded: task_completion.points_awarded }
      end
    rescue => e
      @errors << e.message
      { success: false, errors: @errors }
    end

    # Heartbeat with bounds checking
    def heartbeat(session_token)
      @session = VideoWatchSession.find_by(
        session_token: session_token,
        user: @user
      )

      return { success: false } unless @session

      increment = @params[:increment] || 5
      current_duration = @session.watch_duration.to_i + increment
      
      # Bounds check - don't exceed video duration
      current_duration = [current_duration, @task.video_duration].min
      
      @session.update!(watch_duration: current_duration)
      @session.calculate_watch_percentage!

      remaining = [@task.required_watch_seconds - current_duration, 0].max

      { 
        success: true, 
        watch_percentage: @session.watch_percentage,
        watch_duration: @session.watch_duration,
        required_watch_seconds: @task.required_watch_seconds,
        remaining_seconds: remaining,
        completed: current_duration >= @task.required_watch_seconds
      }
    end

    # Report seek event
    def report_seek(session_token)
      @session = VideoWatchSession.find_by(
        session_token: session_token,
        user: @user
      )

      return { success: false } unless @session

      @session.flag_seek!

      if @session.seek_violation?
        @session.abandon!
        { success: false, error: 'Too many seeks', violation: true }
      else
        { success: true, seeks_remaining: MAX_SEEKS - @session.seek_count }
      end
    end

    def abandon_session(session_token)
      @session = VideoWatchSession.find_by(
        session_token: session_token,
        user: @user
      )

      return { success: false } unless @session

      @session.abandon!
      { success: true, message: "Session abandoned" }
    end

    private

    def already_completed?
      TaskCompletion.exists?(user: @user, task: @task)
    end
    
    def active_session_exists?
      VideoWatchSession.active_session_for?(@user, @task)
    end

    def valid_watch_duration?(duration)
      duration >= @task.required_watch_seconds
    end
    
    def clamp_duration(duration)
      [[duration, 0].max, @task.video_duration].min
    end

    def transfer_points(task_completion)
      wallet = @user.wallet || @user.create_wallet!
      wallet.add_points(@task.reward_points)
      
      WalletTransaction.create!(
        wallet: wallet,
        amount: @task.reward_points,
        transaction_type: 'earned',
        source: 'task_completion',
        source_id: task_completion.id,
        description: "Earned from video task: #{@task.title}"
      )
    end

    # Error methods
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
      @errors << "Video was not watched completely (required: #{@task.required_watch_seconds}s)"
      { success: false, errors: @errors }
    end

    def multiple_sessions_error
      @errors << "You already have an active session for this task"
      { success: false, errors: @errors }
    end

    def seek_violation_error
      @errors << "Too many seeks detected - task failed"
      { success: false, errors: @errors }
    end
  end
end
```

---

### Phase 7: Routes Updates

**File:** `config/routes.rb`

Add to existing routes:

```ruby
# In advertiser namespace
namespace :advertiser do
  resources :campaign_wizard do
    collection do
      post :fetch_video_data
    end
  end
end

# In API namespace - verifications
namespace :api do
  resources :tasks, only: [] do
    resources :verifications, only: [] do
      collection do
        post :start
        post :complete
        post :heartbeat
        post :report_seek  # NEW
        get :status
      end
    end
  end
end
```

---

### Phase 8: Campaign Wizard Controller

**File:** `app/controllers/advertiser/campaign_wizard_controller.rb`

Add method:

```ruby
def fetch_video_data
  video_url = params[:url]
  video_id = PlatformPreviewService.extract_youtube_id(video_url)
  
  if video_id
    data = PlatformPreviewService.fetch_youtube_video_data(video_id)
    render json: data
  else
    render json: { success: false, error: 'Invalid YouTube URL' }, status: :unprocessable_entity
  end
rescue => e
  render json: { success: false, error: e.message }, status: :internal_server_error
end
```

---

### Phase 9: API Controller Updates

**File:** `app/controllers/api/verifications_controller.rb`

Add method:

```ruby
# POST /api/tasks/:task_id/verifications/report_seek
def report_seek
  service = Verification::VideoVerificationService.new(
    current_user,
    @task,
    ip_address: request.remote_ip,
    device_fingerprint: params[:device_fingerprint]
  )

  result = service.report_seek(params[:session_token])
  
  if result[:success]
    render json: result, status: :ok
  else
    render json: result, status: :unprocessable_entity
  end
end
```

---

### Phase 10: JavaScript Stimulus Controller

**File:** `app/javascript/controllers/video_modal_controller.js`

```javascript
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["closeBtn", "progressBar", "watchedTime", "remainingTime", "status", "warning"]
  
  static values = {
    taskId: Number,
    videoId: String,
    videoDuration: Number,
    videoType: String,
    minWatchPercentage: Number,
    requiredSeconds: Number,
    heartbeatInterval: Number,
    startUrl: String,
    completeUrl: String,
    heartbeatUrl: String,
    seekReportUrl: String
  }

  connect() {
    this.sessionToken = null
    this.watchDuration = 0
    this.player = null
    this.completed = false
    this.lastTime = 0
    this.seekCount = 0
    this.MAX_SEEKS = 3
    this.isWatching = false
  }

  disconnect() {
    this.cleanup()
  }

  // Open modal and start video
  open() {
    this.element.classList.remove('hidden')
    document.body.style.overflow = 'hidden'
    this.loadYouTubeAPI()
  }

  // Close modal
  close() {
    if (!this.completed && this.sessionToken) {
      this.abandonSession()
    }
    this.cleanup()
    this.element.classList.add('hidden')
    document.body.style.overflow = ''
  }

  cleanup() {
    if (this.progressInterval) clearInterval(this.progressInterval)
    if (this.heartbeatInterval) clearInterval(this.heartbeatInterval)
    if (this.seekInterval) clearInterval(this.seekInterval)
    if (this.speedInterval) clearInterval(this.speedInterval)
    if (this.visibilityHandler) {
      document.removeEventListener('visibilitychange', this.visibilityHandler)
    }
    if (this.player) {
      this.player.destroy()
      this.player = null
    }
  }

  // Load YouTube IFrame API
  loadYouTubeAPI() {
    if (window.YT && window.YT.Player) {
      this.initPlayer()
    } else {
      const tag = document.createElement('script')
      tag.src = "https://www.youtube.com/iframe_api"
      document.body.appendChild(tag)
      window.onYouTubeIframeAPIReady = () => this.initPlayer()
    }
  }

  // Initialize YouTube Player
  initPlayer() {
    const container = document.getElementById('video-container')
    const aspectRatio = this.videoTypeValue === 'shorts' ? '9/16' : '16/9'
    
    container.style.aspectRatio = aspectRatio
    
    this.player = new YT.Player('youtube-player', {
      videoId: this.videoIdValue,
      playerVars: {
        autoplay: 1,
        controls: 0,
        disablekb: 1,
        fs: 0,
        modestbranding: 1,
        playsinline: 1,
        rel: 0,
        iv_load_policy: 3
      },
      events: {
        onReady: (e) => this.onPlayerReady(e),
        onStateChange: (e) => this.onPlayerStateChange(e)
      }
    })
  }

  onPlayerReady(event) {
    this.startSession()
    this.startProgressTracking()
    this.startSeekDetection()
    this.startSpeedCheck()
    this.setupVisibilityDetection()
  }

  onPlayerStateChange(event) {
    switch(event.data) {
      case YT.PlayerState.PLAYING:
        this.isWatching = true
        break
      case YT.PlayerState.PAUSED:
      case YT.PlayerState.BUFFERING:
        this.isWatching = false
        break
      case YT.PlayerState.ENDED:
        this.isWatching = false
        this.watchDuration = this.videoDurationValue
        this.updateProgress()
        break
    }
  }

  // Start session with backend
  async startSession() {
    try {
      const response = await fetch(this.startUrlValue, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken()
        },
        body: JSON.stringify({
          device_fingerprint: this.getDeviceFingerprint()
        })
      })

      const data = await response.json()

      if (data.success) {
        this.sessionToken = data.session_token
        this.startHeartbeat()
      } else {
        this.showError(data.errors?.join(', ') || 'Failed to start session')
      }
    } catch (error) {
      console.error('Failed to start session:', error)
      this.showError('Failed to start video session')
    }
  }

  // Progress tracking
  startProgressTracking() {
    this.progressInterval = setInterval(() => {
      if (this.player && this.player.getCurrentTime && this.isWatching) {
        this.watchDuration = Math.floor(this.player.getCurrentTime())
        this.updateProgress()
      }
    }, 1000)
  }

  updateProgress() {
    const percentage = (this.watchDuration / this.videoDurationValue) * 100
    const requiredPercentage = this.minWatchPercentageValue
    
    // Update progress bar
    this.progressBarTarget.style.width = `${Math.min(percentage, 100)}%`
    
    // Update time display
    this.watchedTimeTarget.textContent = this.formatTime(this.watchDuration)
    const remaining = Math.max(this.requiredSecondsValue - this.watchDuration, 0)
    this.remainingTimeTarget.textContent = remaining > 0 
      ? `Remaining: ${this.formatTime(remaining)}`
      : '✓ Complete!'
    
    // Check if completed
    if (percentage >= requiredPercentage && !this.completed) {
      this.completed = true
      this.enableCloseButton()
      this.completeSession()
    }
  }

  // Dynamic heartbeat based on video type
  startHeartbeat() {
    const interval = this.heartbeatIntervalValue
    if (!interval) return // No heartbeat for shorts
    
    this.heartbeatInterval = setInterval(async () => {
      if (!this.sessionToken || !this.isWatching) return

      try {
        await fetch(this.heartbeatUrlValue, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'X-CSRF-Token': this.getCSRFToken()
          },
          body: JSON.stringify({
            session_token: this.sessionToken,
            increment: Math.floor(interval / 1000)
          })
        })
      } catch (error) {
        console.error('Heartbeat failed:', error)
      }
    }, interval)
  }

  // Seek detection
  startSeekDetection() {
    this.lastTime = 0
    this.seekCount = 0
    
    this.seekInterval = setInterval(() => {
      if (!this.player || !this.player.getCurrentTime) return
      
      const currentTime = this.player.getCurrentTime()
      
      // Detect forward jump > 3 seconds
      if (currentTime - this.lastTime > 3 && this.lastTime > 0) {
        this.seekCount++
        
        if (this.seekCount > this.MAX_SEEKS) {
          this.flagSeekingViolation()
          return
        }
        
        // Report to server
        this.reportSeek()
        this.showWarning(`Seeking detected (${this.seekCount}/${this.MAX_SEEKS})`)
      }
      
      this.lastTime = currentTime
    }, 1000)
  }

  // Speed check
  startSpeedCheck() {
    this.speedInterval = setInterval(() => {
      if (!this.player || !this.player.getPlaybackRate) return
      
      const rate = this.player.getPlaybackRate()
      
      if (rate !== 1) {
        this.player.setPlaybackRate(1)
        this.showWarning('Playback speed must be normal (1x)')
      }
    }, 5000)
  }

  // Tab visibility detection
  setupVisibilityDetection() {
    this.visibilityHandler = () => {
      if (document.hidden) {
        this.isWatching = false
        this.showWarning('Stay on this tab to earn points')
      } else {
        this.isWatching = this.player?.getPlayerState() === YT.PlayerState.PLAYING
      }
    }
    
    document.addEventListener('visibilitychange', this.visibilityHandler)
  }

  // Complete session
  async completeSession() {
    if (!this.sessionToken) return

    try {
      const response = await fetch(this.completeUrlValue, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken()
        },
        body: JSON.stringify({
          session_token: this.sessionToken,
          watch_duration: this.watchDuration
        })
      })

      const data = await response.json()

      if (data.success) {
        this.showSuccess(data.points_awarded)
      } else {
        this.showError(data.errors?.join(', ') || 'Verification failed')
      }
    } catch (error) {
      console.error('Failed to complete session:', error)
      this.showError('Failed to complete verification')
    }
  }

  // Report seek to server
  async reportSeek() {
    if (!this.sessionToken) return

    try {
      await fetch(this.seekReportUrlValue, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken()
        },
        body: JSON.stringify({
          session_token: this.sessionToken
        })
      })
    } catch (error) {
      console.error('Failed to report seek:', error)
    }
  }

  // Abandon session
  async abandonSession() {
    if (!this.sessionToken) return

    try {
      await fetch(this.completeUrlValue.replace('complete', 'abandon'), {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken()
        },
        body: JSON.stringify({
          session_token: this.sessionToken
        })
      })
    } catch (error) {
      console.error('Failed to abandon session:', error)
    }
  }

  flagSeekingViolation() {
    this.abandonSession()
    this.cleanup()
    this.showError('Too many seeks detected. Task failed.')
  }

  enableCloseButton() {
    this.closeBtnTarget.disabled = false
    this.closeBtnTarget.classList.remove('opacity-30', 'cursor-not-allowed')
    this.closeBtnTarget.classList.add('hover:text-white')
  }

  // UI helpers
  showSuccess(points) {
    this.statusTarget.innerHTML = `
      <p class="text-green-400 text-lg font-bold">✓ Verified!</p>
      <p class="text-white/70">+${points} points earned</p>
    `
  }

  showError(message) {
    this.warningTarget.textContent = message
    this.warningTarget.classList.remove('hidden')
  }

  showWarning(message) {
    this.warningTarget.textContent = message
    this.warningTarget.classList.remove('hidden')
    
    setTimeout(() => {
      this.warningTarget.classList.add('hidden')
    }, 3000)
  }

  formatTime(seconds) {
    const mins = Math.floor(seconds / 60)
    const secs = seconds % 60
    return `${mins}:${secs.toString().padStart(2, '0')}`
  }

  getCSRFToken() {
    const meta = document.querySelector('meta[name="csrf-token"]')
    return meta ? meta.getAttribute('content') : ''
  }

  getDeviceFingerprint() {
    // Simple fingerprint - can be enhanced
    return `${navigator.userAgent}-${screen.width}x${screen.height}`
  }
}
```

---

## 🧪 Testing Checklist

### Backend Tests

- [ ] YouTube API integration works
- [ ] Video type detection correct for all durations
- [ ] Points calculation within expected ranges
- [ ] Session creation prevents duplicates
- [ ] Heartbeat updates correctly
- [ ] Completion validates watch duration
- [ ] Seek detection and reporting
- [ ] Bounds checking on all duration inputs

### Frontend Tests

- [ ] YouTube IFrame API loads
- [ ] Progress tracking accurate
- [ ] Popup behavior correct
- [ ] Close button disabled until complete
- [ ] Seek detection works
- [ ] Speed check works
- [ ] Tab visibility detection
- [ ] Dynamic heartbeat intervals

### Integration Tests

- [ ] Complete flow: URL → Task → Watch → Points
- [ ] Different video types behave correctly
- [ ] Edge cases: private videos, deleted videos
- [ ] Network failures handled gracefully
- [ ] Multiple tabs blocked correctly

---

## 📋 Implementation Order

| Day | Tasks |
|-----|-------|
| **Day 1** | Add yt gem, create initializer, add env variable |
| **Day 2** | Create and run migration |
| **Day 3** | Update PlatformPreviewService |
| **Day 4** | Update Task and VideoWatchSession models |
| **Day 5** | Update VideoVerificationService |
| **Day 6** | Update routes and controllers |
| **Day 7** | Create frontend popup and JS controller |
| **Day 8** | Testing and bug fixes |

---

## 🚀 Deployment Checklist

1. [ ] Add `YOUTUBE_API_KEY` to environment variables
2. [ ] Run `bundle install`
3. [ ] Run `rails db:migrate`
4. [ ] Clear Rails cache: `rails cache:clear`
5. [ ] Test video data fetching
6. [ ] Monitor YouTube API quota usage
7. [ ] Set up error tracking for API failures

---

## 📈 Future Optimizations (Post-MVP)

### 1️⃣ Redis Session Store for Heartbeat Scaling

**Problem:** Writing heartbeats to database every 10-15 seconds creates massive load with 1000+ concurrent users.

**Solution:** Use Redis for session state with eventual DB persistence:

```ruby
# config/initializers/redis.rb
REDIS = Redis.new(url: ENV.fetch('REDIS_URL', 'redis://localhost:6379/0'))

# app/services/verification/redis_session_store.rb
module Verification
  class RedisSessionStore
    SESSION_TTL = 2.hours
    HEARTBEAT_TTL = 30.seconds
    
    def initialize(user, task)
      @user = user
      @task = task
      @session_key = "video_session:#{@user.id}:#{@task.id}"
      @heartbeat_key = "video_heartbeat:#{@user.id}:#{@task.id}"
    end
    
    # Create session in Redis (fast)
    def create_session(metadata = {})
      return false if session_exists?
      
      session_data = {
        user_id: @user.id,
        task_id: @task.id,
        started_at: Time.current.iso8601,
        watch_duration: 0,
        seek_count: 0,
        **metadata
      }.to_json
      
      REDIS.setex(@session_key, SESSION_TTL, session_data)
      true
    end
    
    # Update heartbeat (fast - no DB hit)
    def update_heartbeat(increment)
      current = get_session
      return false unless current
      
      current['watch_duration'] += increment
      current['watch_duration'] = [current['watch_duration'], @task.video_duration].min
      
      REDIS.setex(@session_key, SESSION_TTL, current.to_json)
      
      # Track last heartbeat for stale detection
      REDIS.setex(@heartbeat_key, HEARTBEAT_TTL, Time.current.iso8601)
      
      current
    end
    
    # Check for stale session (no heartbeat in 30s)
    def stale?
      !REDIS.exists?(@heartbeat_key)
    end
    
    # Get current session
    def get_session
      data = REDIS.get(@session_key)
      data ? JSON.parse(data) : nil
    end
    
    # Persist to database (call on completion or cleanup)
    def persist_to_database!
      session_data = get_session
      return nil unless session_data
      
      VideoWatchSession.create!(
        user_id: session_data['user_id'],
        task_id: session_data['task_id'],
        session_token: SecureRandom.uuid,
        started_at: Time.parse(session_data['started_at']),
        watch_duration: session_data['watch_duration'],
        seek_count: session_data['seek_count'],
        status: 'completed',
        completed_at: Time.current
      )
    ensure
      REDIS.del(@session_key)
      REDIS.del(@heartbeat_key)
    end
    
    def session_exists?
      REDIS.exists?(@session_key)
    end
    
    def increment_seek!
      current = get_session
      return false unless current
      
      current['seek_count'] += 1
      REDIS.setex(@session_key, SESSION_TTL, current.to_json)
      current['seek_count']
    end
  end
end
```

**Migration Strategy:**
```ruby
# Use Redis for new sessions, fallback to DB if Redis unavailable
def start_session
  if Rails.configuration.use_redis_sessions
    RedisSessionStore.new(@user, @task).create_session(params)
  else
    # Fallback to database
    VideoWatchSession.get_or_create(@user, @task, params)
  end
end
```

**Performance Comparison:**
| Operation | Database | Redis | Improvement |
|-----------|----------|-------|-------------|
| Create Session | ~50ms | ~1ms | 50x faster |
| Heartbeat Update | ~30ms | ~0.5ms | 60x faster |
| 1000 concurrent users | 1000 writes/15s | 1000 writes/15s (in-memory) | ~100x less DB load |

---

### 2️⃣ Enhanced Device Fingerprinting

**Problem:** Simple fingerprint (`userAgent + screen size`) is easily spoofed and produces many false positives.

**Solution:** Use FingerprintJS for robust fraud detection:

```ruby
# Gemfile
gem 'fingerprintjs-rails' # or use the JS library directly
```

**JavaScript Integration:**
```javascript
// app/javascript/controllers/video_verification_controller.js

import FingerprintJS from '@fingerprintjs/fingerprintjs'

export default class extends Controller {
  async getEnhancedFingerprint() {
    // Initialize FingerprintJS
    const fp = await FingerprintJS.load()
    
    // Get visitor identifier (stable across sessions)
    const result = await fp.get()
    
    return {
      visitor_id: result.visitorId, // Stable identifier
      confidence: result.confidence.score, // 0-1 confidence score
      
      // Additional components for debugging
      components: {
        platform: result.components.platform?.value,
        timezone: result.components.timezone?.value,
        language: result.components.language?.value,
        screen_resolution: `${screen.width}x${screen.height}x${screen.colorDepth}`,
        device_memory: navigator.deviceMemory,
        cpu_cores: navigator.hardwareConcurrency,
        touch_support: 'ontouchstart' in window,
        webgl_renderer: this.getWebGLRenderer()
      }
    }
  }
  
  getWebGLRenderer() {
    try {
      const canvas = document.createElement('canvas')
      const gl = canvas.getContext('webgl') || canvas.getContext('experimental-webgl')
      if (gl) {
        const debugInfo = gl.getExtension('WEBGL_debug_renderer_info')
        return debugInfo ? gl.getParameter(debugInfo.UNMASKED_RENDERER_WEBGL) : 'unknown'
      }
    } catch (e) {
      return 'unknown'
    }
  }
  
  async startSession() {
    const fingerprint = await this.getEnhancedFingerprint()
    
    const response = await fetch(this.startUrlValue, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': this.getCSRFToken()
      },
      body: JSON.stringify({
        device_fingerprint: fingerprint.visitor_id,
        fingerprint_confidence: fingerprint.confidence,
        device_metadata: fingerprint.components
      })
    })
    // ...
  }
}
```

**Backend Integration:**
```ruby
# Migration
add_column :video_watch_sessions, :device_fingerprint, :string
add_column :video_watch_sessions, :fingerprint_confidence, :decimal, precision: 3, scale: 2
add_column :video_watch_sessions, :device_metadata, :jsonb, default: {}

# In VideoWatchSession model
def same_device?(other_session)
  return false unless device_fingerprint.present? && other_session.device_fingerprint.present?
  
  device_fingerprint == other_session.device_fingerprint
end

# Detect same device, different accounts
def self.detect_device_fraud(fingerprint)
  where(device_fingerprint: fingerprint)
    .where.not(user_id: current_user.id)
    .where('created_at > ?', 30.days.ago)
    .count > 3 # Same device used by 3+ different accounts
end
```

**Suspicion Scoring:**
```ruby
class DeviceTrustService
  def self.calculate_trust_score(fingerprint_data, user)
    score = 100
    
    # New fingerprint for this user
    known = VideoWatchSession.where(user: user, device_fingerprint: fingerprint_data[:visitor_id]).exists?
    score -= 20 unless known
    
    # Low confidence fingerprint
    score -= 30 if fingerprint_data[:confidence] < 0.7
    
    # Fingerprint shared by many users (potential fraud)
    shared_count = VideoWatchSession.where(device_fingerprint: fingerprint_data[:visitor_id])
                                     .distinct.count(:user_id)
    score -= [shared_count * 10, 40].min if shared_count > 1
    
    # Recent failed sessions from this fingerprint
    failed = VideoWatchSession.where(device_fingerprint: fingerprint_data[:visitor_id])
                              .where(status: 'abandoned')
                              .where('created_at > ?', 24.hours.ago)
                              .count
    score -= [failed * 5, 25].min
    
    [score, 0].max
  end
end
```

---

### 3️⃣ Cross-Device Session Management

**Problem:** Multiple tabs are prevented, but users can still cheat by opening the same task on different devices.

**Solution:** Track active sessions across all user devices:

```ruby
# Migration
add_column :user_sessions, :device_fingerprint, :string
add_column :user_sessions, :active_task_id, :integer

# In VideoWatchSession model
class VideoWatchSession < ApplicationRecord
  # Check if user has ANY active session on ANY device
  def self.any_active_session_for?(user, task)
    where(user: user, task: task)
      .where(status: ['started', 'watching'])
      .where('last_heartbeat_at > ?', 1.minute.ago)
      .exists?
  end
  
  # Get all active devices for a user
  def self.active_devices_for(user)
    where(user: user)
      .where(status: ['started', 'watching'])
      .where('last_heartbeat_at > ?', 1.minute.ago)
      .distinct
      .pluck(:device_fingerprint)
  end
end

# In VideoVerificationService
def start_session
  # Check for active session on ANY device
  if VideoWatchSession.any_active_session_for?(@user, @task)
    existing = VideoWatchSession.where(user: @user, task: @task)
                                .where(status: ['started', 'watching'])
                                .order(updated_at: :desc)
                                .first
    
    @errors << "You have an active session on another device"
    return { 
      success: false, 
      errors: @errors,
      active_device: existing.device_metadata&.dig('platform') || 'unknown device',
      session_started: existing.started_at
    }
  end
  
  # Continue with new session
  # ...
end
```

**User Notification:**
```javascript
// Show user which device has the active session
if (!result.success && result.active_device) {
  this.showError(
    `You have an active session on ${result.active_device}. ` +
    `Please complete or close that session first.`
  )
  
  // Offer to transfer session
  if (confirm('Transfer session to this device? (Progress will be saved)')) {
    this.transferSession()
  }
}
```

---

### 4️⃣ Reward Calculation Precision

**Problem:** Float division and rounding can cause inconsistent point calculations.

**Solution:** Use precise calculation with clear rounding rules:

```ruby
# In Task model
class Task < ApplicationRecord
  # Rounding mode configuration
  REWARD_ROUNDING_MODE = :ceil  # Always round up in user's favor
  PERCENTAGE_ROUNDING_MODE = :ceil
  
  def cache_video_metrics
    self.min_watch_percentage = video_type == 'shorts' ? 100 : 80
    
    # Use exact fraction for required seconds, then round UP
    exact_seconds = Rational(video_duration * min_watch_percentage, 100)
    self.required_watch_seconds = exact_seconds.ceil
  end
  
  # Calculate reward with precision
  def calculate_reward(base_points = nil)
    base = base_points || suggested_points_for_video(video_type)[:default]
    
    # Apply any multipliers
    multiplier = calculate_multiplier
    
    exact_reward = Rational(base * multiplier)
    
    # Round UP (user favorable)
    exact_reward.ceil
  end
  
  private
  
  def calculate_multiplier
    multiplier = 1.0
    
    # Bonus for first-time viewers (prevent abuse)
    # multiplier *= 1.1 if first_time_task?
    
    # Weekend bonus
    multiplier *= 1.2 if weekend?
    
    multiplier
  end
end

# In PointsCalculationService
class PointsCalculationService
  # Always use BigDecimal for financial calculations
  def initialize(task, user)
    @task = task
    @user = user
    @precision = 2 # 2 decimal places for display
  end
  
  def calculate!
    # Get base reward
    base_points = BigDecimal(@task.reward_points.to_s)
    
    # Calculate watch percentage exactly
    watch_ratio = BigDecimal(@session.watch_duration.to_s) / BigDecimal(@task.video_duration.to_s)
    
    # Apply percentage-based bonus/penalty
    adjusted_points = apply_watch_quality_multiplier(base_points, watch_ratio)
    
    # Round to integer points (ceiling for user favor)
    adjusted_points.ceil.to_i
  end
  
  private
  
  def apply_watch_quality_multiplier(points, ratio)
    # Bonus for watching more than required
    if ratio >= 1.0
      points * BigDecimal('1.1') # 10% bonus for watching full video
    elsif ratio >= 0.95
      points * BigDecimal('1.0') # Full points
    elsif ratio >= 0.80
      points * BigDecimal('0.9') # 90% points for minimum required
    else
      BigDecimal('0') # No points
    end
  end
end

# Test for precision
RSpec.describe 'Points Calculation' do
  it 'handles edge cases correctly' do
    # Video: 61 seconds (short)
    # Required: 80% = 48.8 seconds -> rounds to 49 seconds
    task = create(:task, video_duration: 61, min_watch_percentage: 80)
    expect(task.required_watch_seconds).to eq(49)
    
    # Video: 90 seconds
    # Required: 80% = 72 seconds exactly
    task = create(:task, video_duration: 90, min_watch_percentage: 80)
    expect(task.required_watch_seconds).to eq(72)
    
    # Video: 100 seconds
    # Required: 80% = 80 seconds exactly
    task = create(:task, video_duration: 100, min_watch_percentage: 80)
    expect(task.required_watch_seconds).to eq(80)
  end
end
```

---

### 5️⃣ YouTube API Quota Monitoring & Management

**Problem:** YouTube Data API has daily quota limits (default: 10,000 units/day). Multiple advertisers adding videos can exhaust this quickly.

**Solution:** Implement quota tracking, queuing, and fallbacks:

```ruby
# Migration for quota tracking
create_table :api_quota_usages do |t|
  t.string :service, null: false # 'youtube', etc.
  t.date :date, null: false
  t.integer :units_used, default: 0
  t.integer :quota_limit, default: 10000
  t.jsonb :operations, default: []
  t.timestamps
end

add_index :api_quota_usages, [:service, :date], unique: true

# app/services/youtube/quota_manager.rb
module Youtube
  class QuotaManager
    QUOTA_LIMIT = 10_000
    VIDEO_INFO_COST = 7 # units per videos.list call
    
    def initialize
      @today = Date.current
      @cache_key = "youtube_quota:#{@today}"
    end
    
    # Check if we have quota available
    def quota_available?(cost = VIDEO_INFO_COST)
      remaining >= cost
    end
    
    # Current usage
    def used
      Rails.cache.fetch(@cache_key, expires_in: 1.day) do
        ApiQuotaUsage.where(service: 'youtube', date: @today).sum(:units_used)
      end
    end
    
    # Remaining quota
    def remaining
      QUOTA_LIMIT - used
    end
    
    # Track usage
    def track_usage!(cost, operation_name)
      Rails.cache.increment(@cache_key, cost)
      
      ApiQuotaUsage.find_or_create_by(service: 'youtube', date: @today) do |usage|
        usage.quota_limit = QUOTA_LIMIT
      end.increment!(:units_used, cost)
      
      # Log operation for debugging
      log_operation(operation_name, cost)
      
      # Alert if approaching limit
      check_quota_alert!
    end
    
    private
    
    def log_operation(name, cost)
      Rails.logger.info "[YouTube API] #{name} - Cost: #{cost} | Remaining: #{remaining}"
    end
    
    def check_quota_alert!
      percentage = (remaining.to_f / QUOTA_LIMIT * 100).round
      
      if percentage <= 10
        Rails.logger.warn "[YouTube API] CRITICAL: Only #{percentage}% quota remaining!"
        send_alert(:critical)
      elsif percentage <= 25
        Rails.logger.warn "[YouTube API] WARNING: #{percentage}% quota remaining"
        send_alert(:warning)
      end
    end
    
    def send_alert(level)
      # Send Slack/email notification
      AdminNotifier.youtube_quota_alert(level, remaining).deliver_later
    end
  end
end

# app/jobs/youtube_video_fetch_job.rb
class YoutubeVideoFetchJob < ApplicationJob
  queue_as :low_priority
  
  def perform(video_id, callback_url)
    quota = Youtube::QuotaManager.new
    
    # Check quota before fetching
    unless quota.quota_available?
      # Requeue for later
      YoutubeVideoFetchJob.set(wait: 1.hour).perform_later(video_id, callback_url)
      return
    end
    
    data = PlatformPreviewService.fetch_youtube_video_data(video_id)
    quota.track_usage!(Youtube::QuotaManager::VIDEO_INFO_COST, "fetch_video:#{video_id}")
    
    # Callback to campaign wizard
    Faraday.post(callback_url, data.to_json, 'Content-Type' => 'application/json')
  end
end

# Updated controller with async fetch
class Advertiser::CampaignWizardController < ApplicationController
  def fetch_video_data
    video_id = PlatformPreviewService.extract_youtube_id(params[:url])
    
    unless video_id
      return render json: { success: false, error: 'Invalid YouTube URL' }, status: :unprocessable_entity
    end
    
    quota = Youtube::QuotaManager.new
    
    if quota.quota_available?
      # Sync fetch - immediate response
      data = PlatformPreviewService.fetch_youtube_video_data(video_id)
      quota.track_usage!(Youtube::QuotaManager::VIDEO_INFO_COST, "fetch_video:#{video_id}")
      render json: data
    else
      # Quota exceeded - queue for later
      YoutubeVideoFetchJob.perform_later(video_id, callback_url_for_video_data)
      render json: { 
        success: true, 
        status: 'queued',
        message: 'Processing... Please check back in a moment.'
      }
    end
  rescue => e
    render json: { success: false, error: e.message }, status: :internal_server_error
  end
end
```

**Quota Dashboard for Admins:**
```erb
<!-- app/views/admin/api_quotas/show.html.erb -->
<div class="quota-dashboard">
  <h2>YouTube API Quota Usage</h2>
  
  <div class="quota-meter">
    <div class="progress-bar" style="width: <%= percentage_used %>%"></div>
  </div>
  
  <div class="quota-stats">
    <p>Used: <%= number_with_delimiter(@usage.units_used) %> units</p>
    <p>Remaining: <%= number_with_delimiter(quota_remaining) %> units</p>
    <p>Limit: <%= number_with_delimiter(Youtube::QuotaManager::QUOTA_LIMIT) %> units/day</p>
  </div>
  
  <h3>Recent Operations</h3>
  <table>
    <% @usage.operations.last(20).each do |op| %>
      <tr>
        <td><%= op['name'] %></td>
        <td><%= op['cost'] %> units</td>
        <td><%= op['time'] %></td>
      </tr>
    <% end %>
  </table>
</div>
```

**Cost Optimization Strategies:**
1. **Aggressive Caching**: 24-hour cache for successful fetches
2. **Error Caching**: 5-minute cache for errors to prevent retry spam
3. **Queue Non-Critical Fetches**: Use background jobs during peak hours
4. **Batch Requests**: If multiple videos need fetching, batch them
5. **Fallback to Duration Input**: Allow manual duration input if API unavailable


---

## 📞 Support Resources

- YouTube Data API Documentation: https://developers.google.com/youtube/v3
- yt Gem Documentation: https://github.com/Fullscreen/yt
- YouTube IFrame API: https://developers.google.com/youtube/iframe_api_reference