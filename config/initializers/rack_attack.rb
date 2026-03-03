# frozen_string_literal: true

class Rack::Attack
  # Cache store for tracking requests
  Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new

  # ==========================================
  # SAFELIST - Allow these IPs unrestricted access
  # ==========================================
  safelist('allow-localhost') do |req|
    req.ip == '127.0.0.1' || req.ip == '::1'
  end

  # ==========================================
  # BLOCKLIST - Block malicious IPs
  # ==========================================
  # Block IPs that are known bad actors
  # blocklist('block-bad-ips') do |req|
  #   ['1.2.3.4'].include?(req.ip)
  # end

  # ==========================================
  # THROTTLE - Rate Limiting
  # ==========================================

  # 1. Throttle all requests by IP (100 requests per minute)
  throttle('req/ip', limit: 100, period: 1.minute) do |req|
    req.ip unless req.path.start_with?('/assets', '/packs')
  end

  # 2. Throttle login attempts (5 attempts per minute per IP)
  throttle('login/ip', limit: 5, period: 1.minute) do |req|
    req.ip if req.path == '/users/sign_in' && req.post?
  end

  # 3. Throttle login attempts by email (5 attempts per minute per email)
  throttle('login/email', limit: 5, period: 1.minute) do |req|
    if req.path == '/users/sign_in' && req.post?
      email = req.params['user']['email'] rescue nil
      email.to_s.downcase.gsub(/\s+/, '')
    end
  end

  # 4. Throttle registration attempts (3 per hour per IP)
  throttle('registration/ip', limit: 3, period: 1.hour) do |req|
    req.ip if req.path == '/users' && req.post?
  end

  # 5. Throttle withdrawal requests (5 per minute per user)
  throttle('withdrawals/user', limit: 5, period: 1.minute) do |req|
    if req.path.include?('/withdrawals') && req.post?
      req.env['warden']&.user&.id
    end
  end

  # 6. Throttle API requests (300 per minute per IP)
  throttle('api/ip', limit: 300, period: 1.minute) do |req|
    req.ip if req.path.start_with?('/api/')
  end

  # 7. Throttle password reset requests (3 per hour per email)
  throttle('password-reset/email', limit: 3, period: 1.hour) do |req|
    if req.path == '/users/password' && req.post?
      email = req.params['user']['email'] rescue nil
      email.to_s.downcase.gsub(/\s+/, '')
    end
  end

  # 8. SECURITY: Throttle Instagram verification submissions (5 per hour per user)
  # Prevents brute-force screenshot submissions
  throttle('instagram_verification/user', limit: 5, period: 1.hour) do |req|
    if req.path.include?('instagram_verification') && (req.post? || req.put?)
      req.env['warden']&.user&.id
    end
  end

  # 9. SECURITY: Throttle Instagram verification by IP (10 per hour per IP)
  # Prevents abuse from same network even without account
  throttle('instagram_verification/ip', limit: 10, period: 1.hour) do |req|
    if req.path.include?('instagram_verification') && (req.post? || req.put?)
      req.ip
    end
  end

  # 10. SECURITY: Throttle all verification endpoints (task submissions)
  throttle('task_verification/user', limit: 10, period: 1.hour) do |req|
    if req.path.include?('/tasks/') && req.path.include?('verification') && req.post?
      req.env['warden']&.user&.id
    end
  end

  # ==========================================
  # CUSTOM RESPONSES
  # ==========================================
  
  # Custom response for throttled requests
  self.throttled_responder = lambda do |env|
    retry_after = env['rack.attack.match_data'][:period]
    [
      429,
      { 'Content-Type' => 'application/json', 'Retry-After' => retry_after.to_s },
      [{ error: 'Too many requests. Please try again later.', retry_after: retry_after }.to_json]
    ]
  end

  # Custom response for blocked requests
  self.blocklisted_responder = lambda do |env|
    [
      403,
      { 'Content-Type' => 'application/json' },
      [{ error: 'Access denied.' }.to_json]
    ]
  end
end

# Log blocked and throttled requests
ActiveSupport::Notifications.subscribe(/rack_attack/) do |_name, _start, _finish, _request_id, payload|
  request = payload[:request]
  
  if payload[:request].env['rack.attack.match_type'] == :throttle
    Rails.logger.warn "[Rack::Attack] Throttled: #{request.ip} - #{request.path}"
  elsif payload[:request].env['rack.attack.match_type'] == :blocklist
    Rails.logger.warn "[Rack::Attack] Blocked: #{request.ip} - #{request.path}"
  end
end