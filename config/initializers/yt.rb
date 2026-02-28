# frozen_string_literal: true

# YouTube API Configuration for video verification
# Get your API key from: https://console.cloud.google.com/apis/credentials
Yt.configure do |config|
  config.api_key = ENV.fetch('YOUTUBE_API_KEY', nil)
end