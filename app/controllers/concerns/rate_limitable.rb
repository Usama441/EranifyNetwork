# Rate limiting concern for controllers
# Provides IP-based and user-based rate limiting for verification endpoints

module RateLimitable
  extend ActiveSupport::Concern

  included do
    helper_method :rate_limit_exceeded?
  end

  # Check if rate limit exceeded for verification attempts
  def check_rate_limit!(action_type = 'verification')
    return true if Rails.env.test?

    key = rate_limit_key(action_type)
    limit = rate_limit_for_action(action_type)
    window = rate_limit_window(action_type)

    current_count = Rails.cache.read(key, raw: true).to_i

    if current_count >= limit
      handle_rate_limit_exceeded(action_type, limit, window)
      return false
    end

    # Increment counter
    if current_count == 0
      Rails.cache.write(key, 1, expires_in: window)
    else
      Rails.cache.increment(key)
    end

    true
  end

  # Check if rate limit is exceeded (for display purposes)
  def rate_limit_exceeded?(action_type = 'verification')
    key = rate_limit_key(action_type)
    limit = rate_limit_for_action(action_type)
    current_count = Rails.cache.read(key, raw: true).to_i

    current_count >= limit
  end

  # Get remaining attempts
  def remaining_attempts(action_type = 'verification')
    key = rate_limit_key(action_type)
    limit = rate_limit_for_action(action_type)
    current_count = Rails.cache.read(key, raw: true).to_i

    [limit - current_count, 0].max
  end

  private

  def rate_limit_key(action_type)
    if current_user
      "rate_limit:#{action_type}:user:#{current_user.id}"
    else
      "rate_limit:#{action_type}:ip:#{request.remote_ip}"
    end
  end

  def rate_limit_for_action(action_type)
    case action_type
    when 'verification_start'
      20  # 20 starts per window
    when 'verification_complete'
      10  # 10 completions per window
    when 'verification'
      30  # 30 total verification actions per window
    when 'tracking_click'
      100 # 100 clicks per window
    else
      60  # Default limit
    end
  end

  def rate_limit_window(action_type)
    case action_type
    when 'verification_start', 'verification_complete', 'verification'
      1.hour
    when 'tracking_click'
      1.hour
    else
      1.hour
    end
  end

  def handle_rate_limit_exceeded(action_type, limit, window)
    Rails.logger.warn("Rate limit exceeded for #{action_type} - User: #{current_user&.id}, IP: #{request.remote_ip}")

    render json: {
      success: false,
      error: 'Rate limit exceeded',
      message: "Too many requests. Please try again later.",
      retry_after: window.to_i
    }, status: :too_many_requests
  end
end