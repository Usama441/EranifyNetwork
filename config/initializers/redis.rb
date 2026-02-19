# Redis Configuration for EarnyfyNetwork
# Configure Redis for caching and session storage

redis_url = ENV.fetch("REDIS_URL", "redis://localhost:6379/0")

# Configure Redis connection for caching
Rails.application.config.cache_store = :redis_cache_store, {
  url: redis_url,
  expires_in: 1.hour,
  compress: true,
  compression_threshold: 10.kilobytes
}

# Configure Redis for session storage
# Temporarily disabled to resolve database creation issue
# Rails.application.config.session_store :cookie_store, {
#   expire_after: 24.hours
# }
