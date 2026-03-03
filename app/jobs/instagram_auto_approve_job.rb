# frozen_string_literal: true

# Background job for auto-approving Instagram verifications that have high confidence
# Runs periodically (hourly) to approve pending reviews with high confidence scores
class InstagramAutoApproveJob < ApplicationJob
  queue_as :low

  # Auto-approve pending reviews with high confidence
  def perform
    Rails.logger.info("InstagramAutoApproveJob: Starting auto-approval process")

    # Process verifications that are pending review with high confidence
    approved = Verification::InstagramFollowService.auto_approve_high_confidence(hours_old: 24)

    Rails.logger.info("InstagramAutoApproveJob: Auto-approved #{approved} verifications")

    # Clean up old expired verifications
    cleanup_expired_verifications

    # Report stats
    report_stats
  rescue StandardError => e
    Rails.logger.error("InstagramAutoApproveJob error: #{e.message}")
    raise
  end

  private

  # Clean up expired/old verifications
  def cleanup_expired_verifications
    # Delete failed verifications older than 7 days
    expired = InstagramVerification.failed
      .where('created_at < ?', 7.days.ago)
      .destroy_all.count

    Rails.logger.info("InstagramAutoApproveJob: Cleaned up #{expired} expired verifications")
  end

  # Report statistics
  def report_stats
    stats = {
      pending: InstagramVerification.pending.count,
      pending_review: InstagramVerification.pending_review.count,
      verified: InstagramVerification.verified.where('verified_at > ?', 24.hours.ago).count,
      failed: InstagramVerification.failed.where('created_at > ?', 24.hours.ago).count
    }

    Rails.logger.info("InstagramAutoApproveJob stats: #{stats.to_json}")
  end
end