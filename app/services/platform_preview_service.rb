class PlatformPreviewService
  # Retry configuration for YouTube API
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
    },
    not_embeddable: {
      code: 'NOT_EMBEDDABLE',
      message: 'This video cannot be embedded',
      advertiser_hint: 'Please choose a video that allows embedding'
    }
  }.freeze

  # Platform data with icons, colors, and preview configuration
  PLATFORM_DATA = {
    youtube: {
      name: 'YouTube',
      icon: 'youtube',
      icon_svg: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M23.498 6.186a3.016 3.016 0 0 0-2.122-2.136C19.505 3.545 12 3.545 12 3.545s-7.505 0-9.377.505A3.017 3.017 0 0 0 .502 6.186C0 8.07 0 12 0 12s0 3.93.502 5.814a3.016 3.016 0 0 0 2.122 2.136c1.871.505 9.376.505 9.376.505s7.505 0 9.377-.505a3.015 3.015 0 0 0 2.122-2.136C24 15.93 24 12 24 12s0-3.93-.502-5.814zM9.545 15.568V8.432L15.818 12l-6.273 3.568z"/></svg>',
      color: '#FF0000',
      gradient: 'linear-gradient(135deg, #FF0000, #CC0000)',
      bg_class: 'bg-red-600',
      text_class: 'text-white',
      category: 'Video',
      preview_type: 'embed',
      placeholder_image: 'https://picsum.photos/seed/youtube/800/500.jpg'
    },
    instagram: {
      name: 'Instagram',
      icon: 'instagram',
      icon_svg: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 2.163c3.204 0 3.584.012 4.85.07 3.252.148 4.771 1.691 4.919 4.919.058 1.265.069 1.645.069 4.849 0 3.205-.012 3.584-.069 4.849-.149 3.225-1.664 4.771-4.919 4.919-1.266.058-1.644.07-4.85.07-3.204 0-3.584-.012-4.849-.07-3.26-.149-4.771-1.699-4.919-4.92-.058-1.265-.07-1.644-.07-4.849 0-3.204.013-3.583.07-4.849.149-3.227 1.664-4.771 4.919-4.919 1.266-.057 1.645-.069 4.849-.069zm0-2.163c-3.259 0-3.667.014-4.947.072-4.358.2-6.78 2.618-6.98 6.98-.059 1.281-.073 1.689-.073 4.948 0 3.259.014 3.668.072 4.948.2 4.358 2.618 6.78 6.98 6.98 1.281.058 1.689.072 4.948.072 3.259 0 3.668-.014 4.948-.072 4.354-.2 6.782-2.618 6.979-6.98.059-1.28.073-1.689.073-4.948 0-3.259-.014-3.667-.072-4.947-.196-4.354-2.617-6.78-6.979-6.98-1.281-.059-1.69-.073-4.949-.073zm0 5.838c-3.403 0-6.162 2.759-6.162 6.162s2.759 6.163 6.162 6.163 6.162-2.759 6.162-6.163c0-3.403-2.759-6.162-6.162-6.162zm0 10.162c-2.209 0-4-1.79-4-4 0-2.209 1.791-4 4-4s4 1.791 4 4c0 2.21-1.791 4-4 4zm6.406-11.845c-.796 0-1.441.645-1.441 1.44s.645 1.44 1.441 1.44c.795 0 1.439-.645 1.439-1.44s-.644-1.44-1.439-1.44z"/></svg>',
      color: '#E1306C',
      gradient: 'linear-gradient(135deg, #E1306C, #F77737)',
      bg_class: 'bg-gradient-to-br from-pink-500 to-orange-400',
      text_class: 'text-white',
      category: 'Social',
      preview_type: 'image',
      placeholder_image: 'https://picsum.photos/seed/instagram/800/500.jpg'
    },
    tiktok: {
      name: 'TikTok',
      icon: 'music',
      icon_svg: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M19.59 6.69a4.83 4.83 0 0 1-3.77-4.25V2h-3.45v13.67a2.89 2.89 0 0 1-5.2 1.74 2.89 2.89 0 0 1 2.31-4.64 2.93 2.93 0 0 1 .88.13V9.4a6.84 6.84 0 0 0-1-.05A6.33 6.33 0 0 0 5 20.1a6.34 6.34 0 0 0 10.86-4.43v-7a8.16 8.16 0 0 0 4.77 1.52v-3.4a4.85 4.85 0 0 1-1-.1z"/></svg>',
      color: '#69C9D0',
      gradient: 'linear-gradient(135deg, #69C9D0, #EE1D52)',
      bg_class: 'bg-gradient-to-br from-cyan-400 to-pink-500',
      text_class: 'text-white',
      category: 'Social',
      preview_type: 'image',
      placeholder_image: 'https://picsum.photos/seed/tiktok/800/500.jpg'
    },
    facebook: {
      name: 'Facebook',
      icon: 'facebook',
      icon_svg: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M24 12.073c0-6.627-5.373-12-12-12s-12 5.373-12 12c0 5.99 4.388 10.954 10.125 11.854v-8.385H7.078v-3.47h3.047V9.43c0-3.007 1.792-4.669 4.533-4.669 1.312 0 2.686.235 2.686.235v2.953H15.83c-1.491 0-1.956.925-1.956 1.874v2.25h3.328l-.532 3.47h-2.796v8.385C19.612 23.027 24 18.062 24 12.073z"/></svg>',
      color: '#1877F2',
      gradient: 'linear-gradient(135deg, #1877F2, #0D5BBF)',
      bg_class: 'bg-blue-600',
      text_class: 'text-white',
      category: 'Social',
      preview_type: 'image',
      placeholder_image: 'https://picsum.photos/seed/facebook/800/500.jpg'
    },
    twitter: {
      name: 'Twitter',
      icon: 'twitter',
      icon_svg: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z"/></svg>',
      color: '#1DA1F2',
      gradient: 'linear-gradient(135deg, #1DA1F2, #0D8BD9)',
      bg_class: 'bg-sky-500',
      text_class: 'text-white',
      category: 'Social',
      preview_type: 'image',
      placeholder_image: 'https://picsum.photos/seed/twitter/800/500.jpg'
    },
    linkedin: {
      name: 'LinkedIn',
      icon: 'linkedin',
      icon_svg: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M20.447 20.452h-3.554v-5.569c0-1.328-.027-3.037-1.852-3.037-1.853 0-2.136 1.445-2.136 2.939v5.667H9.351V9h3.414v1.561h.046c.477-.9 1.637-1.85 3.37-1.85 3.601 0 4.267 2.37 4.267 5.455v6.286zM5.337 7.433c-1.144 0-2.063-.926-2.063-2.065 0-1.138.92-2.063 2.063-2.063 1.14 0 2.064.925 2.064 2.063 0 1.139-.925 2.065-2.064 2.065zm1.782 13.019H3.555V9h3.564v11.452zM22.225 0H1.771C.792 0 0 .774 0 1.729v20.542C0 23.227.792 24 1.771 24h20.451C23.2 24 24 23.227 24 22.271V1.729C24 .774 23.2 0 22.222 0h.003z"/></svg>',
      color: '#0A66C2',
      gradient: 'linear-gradient(135deg, #0A66C2, #084E8A)',
      bg_class: 'bg-blue-700',
      text_class: 'text-white',
      category: 'Social',
      preview_type: 'image',
      placeholder_image: 'https://picsum.photos/seed/linkedin/800/500.jpg'
    },
    android: {
      name: 'Android App',
      icon: 'smartphone',
      icon_svg: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="5" y="2" width="14" height="20" rx="2" ry="2"/><line x1="12" y1="18" x2="12.01" y2="18"/></svg>',
      color: '#3DDC84',
      gradient: 'linear-gradient(135deg, #3DDC84, #2BC471)',
      bg_class: 'bg-green-500',
      text_class: 'text-white',
      category: 'App',
      preview_type: 'image',
      placeholder_image: 'https://picsum.photos/seed/android/800/500.jpg'
    },
    ios: {
      name: 'iOS App',
      icon: 'apple',
      icon_svg: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13 3.5c.73-.83 1.94-1.46 2.94-1.5.13 1.17-.34 2.35-1.04 3.19-.69.85-1.83 1.51-2.95 1.42-.15-1.15.41-2.35 1.05-3.11z"/></svg>',
      color: '#147EFB',
      gradient: 'linear-gradient(135deg, #147EFB, #0A5DC2)',
      bg_class: 'bg-blue-500',
      text_class: 'text-white',
      category: 'App',
      preview_type: 'image',
      placeholder_image: 'https://picsum.photos/seed/ios/800/500.jpg'
    },
    website: {
      name: 'Website',
      icon: 'globe',
      icon_svg: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"/><line x1="2" y1="12" x2="22" y2="12"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg>',
      color: '#6366F1',
      gradient: 'linear-gradient(135deg, #6366F1, #4F46E5)',
      bg_class: 'bg-indigo-500',
      text_class: 'text-white',
      category: 'Web',
      preview_type: 'image',
      placeholder_image: 'https://picsum.photos/seed/website/800/500.jpg'
    },
    google_maps: {
      name: 'Google Maps',
      icon: 'map-pin',
      icon_svg: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/></svg>',
      color: '#34A853',
      gradient: 'linear-gradient(135deg, #34A853, #2D8B45)',
      bg_class: 'bg-green-600',
      text_class: 'text-white',
      category: 'Local',
      preview_type: 'image',
      placeholder_image: 'https://picsum.photos/seed/maps/800/500.jpg'
    }
  }.freeze

  # Default platform for unknown platforms
  DEFAULT_PLATFORM = {
    name: 'Platform',
    icon: 'layers',
    icon_svg: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polygon points="12 2 2 7 12 12 22 7 12 2"/><polyline points="2 17 12 22 22 17"/><polyline points="2 12 12 17 22 12"/></svg>',
    color: '#3b82f6',
    gradient: 'linear-gradient(135deg, #3b82f6, #2563eb)',
    bg_class: 'bg-blue-500',
    text_class: 'text-white',
    category: 'Other',
    preview_type: 'image',
    placeholder_image: 'https://picsum.photos/seed/default/800/500.jpg'
  }.freeze

  # Get platform data by platform key
  def self.get_platform_data(platform)
    return DEFAULT_PLATFORM if platform.blank?
    PLATFORM_DATA[platform.to_sym] || DEFAULT_PLATFORM
  end

  # Get all platforms for selection
  def self.all_platforms
    PLATFORM_DATA
  end

  # Get platforms by category
  def self.platforms_by_category(category)
    PLATFORM_DATA.select { |_, data| data[:category] == category }
  end

  # Check if platform supports embed
  def self.supports_embed?(platform)
    data = get_platform_data(platform)
    data[:preview_type] == 'embed'
  end

  # Extract YouTube video ID from URL
  # Supports: regular videos, shorts, embed URLs, and youtu.be short links
  def self.extract_youtube_id(url)
    return nil if url.blank?
    
    patterns = [
      /youtube\.com\/shorts\/([^&\?\/]+)/,  # YouTube Shorts: youtube.com/shorts/VIDEO_ID
      /(?:youtube\.com\/watch\?v=|youtu\.be\/|youtube\.com\/embed\/)([^&\?\/]+)/,  # Regular, short link, embed
      /youtube\.com\/v\/([^&\?\/]+)/  # Old embed format
    ]
    
    patterns.each do |pattern|
      match = url.match(pattern)
      return match[1] if match
    end
    
    nil
  end

  # Get YouTube thumbnail URL
  def self.youtube_thumbnail(video_id, quality = 'maxresdefault')
    return nil if video_id.blank?
    "https://img.youtube.com/vi/#{video_id}/#{quality}.jpg"
  end

  # Get YouTube embed URL
  def self.youtube_embed_url(video_id)
    return nil if video_id.blank?
    "https://www.youtube.com/embed/#{video_id}"
  end

  # ============================================================
  # YOUTUBE VIDEO DATA FETCHING WITH COMPREHENSIVE ERROR HANDLING
  # ============================================================

  # Fetch complete video data from YouTube with retry logic
  def self.fetch_youtube_video_data_with_retry(video_id, retry_count = 0)
    return { success: false, error: 'Video ID is required' } if video_id.blank?

    # Check success cache first (24 hours)
    cached = Rails.cache.read("youtube_video_#{video_id}")
    return cached if cached.present?

    # Check error cache (5 minutes to prevent API spam)
    cached_error = Rails.cache.read("youtube_video_error_#{video_id}")
    return cached_error if cached_error.present?

    begin
      video = Yt::Video.new(id: video_id)

      # Check video status
      privacy_status = video.status&.privacy_status

      case privacy_status
      when 'private'
        return error_response(:private)
      when 'unlisted'
        # Allow unlisted but warn
        return build_video_response(video, warning: VIDEO_ERROR_TYPES[:unlisted])
      end

      # Check if embeddable
      unless video.embeddable?
        return error_response(:not_embeddable)
      end

      # Success - build and cache response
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

  # Alias for simpler calls
  def self.fetch_youtube_video_data(video_id)
    fetch_youtube_video_data_with_retry(video_id)
  end

  # Determine video type based on duration
  # Video Categories:
  # - Shorts: 0-60 sec (100% watch required)
  # - Short: 1-5 min (61-300 sec)
  # - Medium: 5-15 min (301-900 sec)
  # - Long: 15-35 min (901-2100 sec)
  # - Extra Long: 35+ min (2100+ sec)
  def self.determine_video_type(duration_seconds)
    return 'shorts' if duration_seconds.nil? || duration_seconds <= 60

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

  # Minimum watch percentage required based on video type
  def self.min_watch_percentage_for_type(video_type)
    video_type == 'shorts' ? 100 : 80
  end

  # Heartbeat interval in milliseconds based on video type
  # All video types now use 1 second interval for more responsive tracking
  def self.heartbeat_interval_ms(video_type)
    1000  # 1 second for all video types
  end

  # Checkpoint interval for long videos (in seconds)
  def self.checkpoint_interval(video_type)
    case video_type
    when 'long' then 300  # 5 minutes
    when 'extra_long' then 300  # 5 minutes
    else nil
    end
  end

  # Maximum checkpoints allowed
  def self.max_checkpoints(video_type)
    case video_type
    when 'long' then 3
    when 'extra_long' then 5
    else 0
    end
  end

  # Resume window in hours
  def self.resume_window_hours(video_type)
    case video_type
    when 'long' then 24
    when 'extra_long' then 48
    else 0
    end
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

  # ============================================================
  # PRIVATE HELPER METHODS
  # ============================================================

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
    min_percentage = min_watch_percentage_for_type(video_type)
    required_seconds = (duration_seconds * min_percentage / 100.0).ceil

    result = {
      success: true,
      video_id: video.id,
      title: video.title,
      description: video.description&.truncate(500),
      thumbnail_url: youtube_thumbnail(video.id),
      duration: duration_seconds,
      duration_formatted: format_duration(duration_seconds),
      video_type: video_type,
      min_watch_percentage: min_percentage,
      required_watch_seconds: required_seconds,
      suggested_points: suggested_points_for_video(video_type),
      embeddable: video.embeddable?,
      privacy_status: video.status&.privacy_status,
      heartbeat_interval_ms: heartbeat_interval_ms(video_type),
      checkpoint_interval: checkpoint_interval(video_type),
      max_checkpoints: max_checkpoints(video_type),
      resume_window_hours: resume_window_hours(video_type)
    }

    # Add warning for unlisted videos
    result[:warning] = warning if warning.present?

    # Cache successful response for 24 hours
    Rails.cache.write("youtube_video_#{video.id}", result, expires_in: 24.hours)

    result
  end
end