# Cleans up expired verification sessions and tokens
class VerificationCleanupJob < ApplicationJob
  queue_as :low

  def perform
    cleanup_expired_tokens
    cleanup_expired_video_sessions
    cleanup_abandoned_sessions
  end

  private

  # Remove expired verification tokens
  def cleanup_expired_tokens
    expired_count = TaskVerificationToken
      .where('expires_at < ?', Time.current)
      .where(status: 'pending')
      .update_all(status: 'expired')

    Rails.logger.info("Expired #{expired_count} verification tokens")
  end

  # Clean up expired video watch sessions
  def cleanup_expired_video_sessions
    expired_sessions = VideoWatchSession
      .started
      .where('started_at < ?', 30.minutes.ago)

    expired_count = expired_sessions.update_all(status: 'abandoned')

    Rails.logger.info("Abandoned #{expired_count} expired video sessions")
  end

  # Mark truly abandoned sessions (user left without completing)
  def cleanup_abandoned_sessions
    # Video sessions that haven't had activity in 10 minutes
    abandoned = VideoWatchSession
      .started
      .where('updated_at < ?', 10.minutes.ago)
      .where(watch_duration: nil)

    abandoned.find_each do |session|
      session.abandon!
    end

    Rails.logger.info("Processed #{abandoned.count} abandoned sessions")
  end
end