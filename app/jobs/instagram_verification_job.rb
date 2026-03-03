# frozen_string_literal: true

# Background job for processing Instagram follow verifications
# Queued when a user submits a screenshot for verification
class InstagramVerificationJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :polynomially_longer, attempts: 3

  # Process the verification
  # @param verification_id [Integer] The InstagramVerification ID
  def perform(verification_id)
    verification = InstagramVerification.find_by(id: verification_id)
    
    unless verification
      Rails.logger.warn("InstagramVerificationJob: Verification #{verification_id} not found")
      return
    end

    # Skip if already processed
    if verification.completed? || verification.failed?
      Rails.logger.info("InstagramVerificationJob: Verification #{verification_id} already processed (#{verification.status})")
      return
    end

    # Process the verification
    service = Verification::InstagramFollowService.new(verification)
    
    if service.process
      Rails.logger.info("InstagramVerificationJob: Verification #{verification_id} processed successfully")
      
      # Notify user if approved
      if verification.verified?
        notify_user(verification)
      end
    else
      Rails.logger.warn("InstagramVerificationJob: Verification #{verification_id} failed - #{service.error}")
    end
  rescue StandardError => e
    Rails.logger.error("InstagramVerificationJob error: #{e.message}")
    raise
  end

  private

  # Send notification to user about verification result
  def notify_user(verification)
    return unless verification.user

    Notification.create!(
      user: verification.user,
      title: 'Task Verification Complete',
      message: "Your Instagram follow task has been verified and approved!",
      notification_type: 'task_completed',
      reference: verification.task_completion,
      priority: 'normal'
    )
  rescue StandardError => e
    Rails.logger.error("Failed to send notification: #{e.message}")
  end
end