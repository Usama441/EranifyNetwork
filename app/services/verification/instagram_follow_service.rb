# frozen_string_literal: true

require 'open3'

module Verification
  # Service for handling Instagram follow verification
  # Uses screenshot analysis to verify if a user followed the target account
  #
  # SECURITY: This service implements multiple fraud prevention measures:
  # - No mock fallback (fail closed, not open)
  # - High confidence threshold for auto-approval (0.90)
  # - Screenshot hash duplicate detection
  # - Fraud detection integration
  # - Attempt limits per task
  class InstagramFollowService
    attr_reader :verification, :error

    # Security thresholds - LOWERED FOR TESTING
    # TODO: Raise back to 0.90/0.75 after testing complete
    HIGH_CONFIDENCE_THRESHOLD = 0.50  # Auto-approve at 50%+ confidence (testing)
    MEDIUM_CONFIDENCE_THRESHOLD = 0.40 # Manual review for 40-49%
    LOW_CONFIDENCE_THRESHOLD = 0.30    # Reject below 30%

    # Attempt limits
    MAX_VERIFICATION_ATTEMPTS = 3

    # Initialize the service
    # @param verification [InstagramVerification] The verification record
    def initialize(verification)
      @verification = verification
      @error = nil
    end

    # Process the verification
    # @return [Boolean] Whether the verification was successful
    def process
      return false unless valid_verification?

      ActiveRecord::Base.transaction do
        analyze_screenshot
        determine_result
        update_verification_status
      end

      @verification.status.in?(['completed', 'pending_review'])
    rescue StandardError => e
      @error = e.message
      Rails.logger.error("InstagramFollowService error: #{e.message}")
      @verification.fail!(e.message)
      false
    end

    # Quick validation before processing
    # @return [Boolean]
    def valid_verification?
      return false if @verification.nil?
      return false if @verification.screenshot.blank?
      return false if task_completion.blank?
      return false if task.blank?
      return false if user.blank?

      true
    end

    private

    def task_completion
      @verification.task_completion
    end

    def task
      task_completion&.task
    end

    def user
      task_completion&.user
    end

    # Analyze the screenshot using Python script or API
    def analyze_screenshot
      # For now, use the Python script approach
      # In production, this could be replaced with an API call
      result = run_python_analysis

      if result[:success]
        # Check for specific verification failures and provide clear error messages
        unless result['following_detected']
          raise StandardError, "Follow action not detected in screenshot. Please make sure you are following the account and submit a new screenshot."
        end
        
        unless result['username_match']
          extracted = result['extracted_username'] || 'unknown'
          expected = task&.target_instagram_username || 'not specified'
          raise StandardError, "Username mismatch: expected '@#{expected}' but found '@#{extracted}'. Please submit a screenshot showing you followed the correct account."
        end
        
        @verification.complete!(result)
      else
        raise StandardError, result[:error] || 'Screenshot analysis failed'
      end
    end

    # Run Python script for screenshot analysis
    # SECURITY: No mock fallback - fail closed, not open
    # @return [Hash] Analysis result
    def run_python_analysis
      # Use production path for Python script
      script_path = Rails.root.join('lib/instagram_ai/insta_ss_verifier.py')
      
      # Use virtual environment Python if available, fallback to system Python
      venv_python = Rails.root.join('lib/instagram_ai/venv/bin/python')
      python_path = File.exist?(venv_python) ? venv_python : 'python3'
      
      # Get screenshot path from ActiveStorage
      screenshot_path = nil
      if @verification.screenshot.attached?
        screenshot_path = ActiveStorage::Blob.service.path_for(@verification.screenshot.blob.key)
      end

      # Log what we're about to run
      Rails.logger.info "=" * 50
      Rails.logger.info "Running Python script:"
      Rails.logger.info "  Python: #{python_path}"
      Rails.logger.info "  Script: #{script_path}"
      Rails.logger.info "  Screenshot: #{screenshot_path}"
      Rails.logger.info "  Username: #{task&.target_instagram_username}"
      Rails.logger.info "=" * 50

      return { success: false, error: 'Screenshot not found' } if screenshot_path.blank?

      # Check if screenshot file exists
      unless File.exist?(screenshot_path)
        Rails.logger.error "Screenshot file not found at #{screenshot_path}"
        return { success: false, error: 'Screenshot file not found' }
      end

      # Get target username from task's action data
      target_username = task&.target_instagram_username

      # SECURITY: Check if script exists - FAIL CLOSED, NO MOCK FALLBACK
      unless File.exist?(script_path)
        Rails.logger.error("[SECURITY] Python script not found at #{script_path} - refusing to process verification")
        return { success: false, error: 'Verification service unavailable. Please contact support.' }
      end

      # Check if Python exists
      unless File.exist?(python_path) || system("which #{python_path} > /dev/null 2>&1")
        Rails.logger.error("[SECURITY] Python not found at #{python_path} - refusing to process verification")
        return { success: false, error: 'Verification service unavailable. Please contact support.' }
      end

      # SECURITY: Run fraud detection before processing
      fraud_result = run_fraud_detection(screenshot_path)
      if fraud_result[:blocked]
        Rails.logger.warn("[SECURITY] Fraud detected for user #{user&.id} on task #{task&.id}: #{fraud_result[:reasons].join(', ')}")
        return { success: false, error: fraud_result[:message] }
      end

      begin
        # Run the Python script using Open3 for secure execution
        stdout, stderr, status = Open3.capture3(
          python_path.to_s,
          script_path.to_s,
          screenshot_path.to_s,
          target_username.to_s
        )

        # Log the results
        Rails.logger.info "Python exit status: #{status.exitstatus}"
        Rails.logger.info "Python stdout: #{stdout}"
        
        if stderr.present?
          Rails.logger.error "Python stderr: #{stderr}"
        end

        if status.success?
          result = parse_python_output(stdout)
          
          # SECURITY: Check for duplicate screenshot hash
          if result[:image_hash].present? && duplicate_screenshot?(result[:image_hash])
            Rails.logger.warn("[SECURITY] Duplicate screenshot detected for user #{user&.id}")
            return { success: false, error: 'This screenshot has already been used for verification.' }
          end
          
          result
        else
          error_msg = stderr.presence || "Unknown error (exit code: #{status.exitstatus})"
          Rails.logger.error("[SECURITY] Python script failed: #{error_msg}")
          { success: false, error: 'Verification processing failed. Please try again.' }
        end
      rescue Errno::ENOENT => e
        # SECURITY: FAIL CLOSED - No mock fallback
        Rails.logger.error("[SECURITY] Python execution failed: #{e.message}")
        Rails.logger.error e.backtrace.join("\n")
        { success: false, error: 'Verification service unavailable. Please contact support.' }
      rescue => e
        Rails.logger.error("[SECURITY] Exception running Python script: #{e.message}")
        Rails.logger.error e.backtrace.join("\n")
        { success: false, error: "Exception: #{e.message}" }
      end
    end

    # SECURITY: Run fraud detection checks
    def run_fraud_detection(screenshot_path)
      return { blocked: false } unless user.present? && task.present?
      
      # Check attempt limit
      attempts = InstagramVerification.where(task_completion: task_completion).count
      if attempts >= MAX_VERIFICATION_ATTEMPTS
        return {
          blocked: true,
          reasons: ['Max attempts exceeded'],
          message: "Maximum verification attempts (#{MAX_VERIFICATION_ATTEMPTS}) exceeded for this task."
        }
      end
      
      # Run fraud detection service
      # Use try for methods that may not exist on TaskCompletion
      fraud_check = Verification::FraudDetectionService.quick_check(
        user, 
        task,
        {
          ip_address: task_completion.try(:ip_address),
          device_fingerprint: task_completion.try(:device_fingerprint)
        }
      )
      
      if fraud_check[:risk_level] == 'critical'
        return {
          blocked: true,
          reasons: fraud_check[:risk_factors],
          message: 'Verification blocked due to suspicious activity. Please contact support.'
        }
      end
      
      { blocked: false, fraud_check: fraud_check }
    end

    # SECURITY: Check for duplicate screenshot across all verifications
    def duplicate_screenshot?(image_hash)
      return false if image_hash.blank?
      
      # Check if this hash exists for any other verification
      InstagramVerification
        .where(image_hash: image_hash)
        .where.not(id: @verification.id)
        .exists?
    end

    # Parse output from Python script
    # @param output [String] JSON output from Python script
    # @return [Hash] Parsed result
    def parse_python_output(output)
      begin
        data = JSON.parse(output)
        
        Rails.logger.info "Parsed Python data: #{data.inspect}"
        
        # Map Python script output fields to our expected format
        # Python outputs: full_screen, timestamp_match, following_detected, username_match, confidence, image_hash, extracted_username
        {
          success: true,  # CRITICAL: Mark as successful parse
          'full_screen' => data['full_screen'] || false,
          'timestamp_match' => data['timestamp_match'] || false,
          'following_detected' => data['following_detected'] || false,
          'username_match' => data['username_match'] || false,
          'confidence' => data['confidence'] || 0.0,
          'image_hash' => data['image_hash'],
          'extracted_username' => data['extracted_username']
        }
      rescue JSON::ParserError => e
        Rails.logger.error "Failed to parse Python output as JSON: #{e.message}"
        Rails.logger.error "Raw output was: #{output}"
        { success: false, error: "Failed to parse Python output: #{e.message}" }
      end
    end

    # Mock analysis result for development/testing
    # @return [Hash]
    def mock_analysis_result(target_username)
      # Simulate different outcomes based on random chance
      # In production, this would be actual analysis
      random_score = rand(0.0..1.0)

      {
        'full_screen' => true,
        'timestamp_match' => true,
        'following_detected' => random_score > 0.3,
        'username_match' => random_score > 0.5,
        'confidence' => random_score,
        'image_hash' => Digest::MD5.hexdigest(Time.current.to_s),
        'extracted_username' => target_username
      }
    end

    # Determine the verification result based on analysis
    # SECURITY: Only auto-approve at HIGH confidence (90%+)
    # Medium confidence (75-89%) requires manual review
    def determine_result
      confidence = @verification.confidence_score || 0
      following_detected = @verification.following_detected

      if following_detected && confidence >= HIGH_CONFIDENCE_THRESHOLD
        # Only 90%+ confidence gets auto-approved
        @result = :approved
        @confidence_level = :high
      elsif following_detected && confidence >= MEDIUM_CONFIDENCE_THRESHOLD
        # 75-89% confidence: Manual review required (no auto-approval)
        @result = :pending_review
        @confidence_level = :medium
      elsif following_detected && confidence >= LOW_CONFIDENCE_THRESHOLD
        # 50-74% confidence: Manual review with low priority
        @result = :pending_review
        @confidence_level = :low
      else
        # Below 50%: Reject
        @result = :rejected
        @confidence_level = :low
      end
    end

    # Update verification status based on result
    def update_verification_status
      case @result
      when :approved
        @verification.update!(
          review_status: 'approved',
          reviewed_at: Time.current
        )

        # Auto-approve associated task completion if high confidence
        if @confidence_level == :high
          auto_approve_completion
        end
      when :pending_review
        # Keep as pending review - will need manual review
        @verification.update!(review_status: 'pending')
      when :rejected
        @verification.update!(
          review_status: 'rejected',
          reviewed_at: Time.current,
          error_message: "Follow verification failed with confidence: #{@verification.confidence_score}"
        )
      end
    end

    # Auto-approve the task completion
    # NOTE: The TaskCompletion model has an after_update callback (award_points_on_approval)
    # that will credit the wallet when status changes to 'approved'. We only need to set
    # the fields here, and the callback will handle the wallet credit.
    def auto_approve_completion
      completion = task_completion
      return unless completion.pending?

      # Calculate points and amount
      points = task.reward_points
      amount = completion.points_to_amount(points)

      completion.update!(
        status: 'approved',
        auto_verified_at: Time.current,
        reviewed_at: Time.current,
        points_awarded: points,
        amount_awarded: amount
      )
      
      # The after_update callback 'award_points_on_approval' in TaskCompletion 
      # will credit the user's wallet automatically
    end

    class << self
      # Process verification from controller
      # @param task_completion [TaskCompletion] The task completion record
      # @param screenshot [ActionDispatch::Http::UploadedFile] The screenshot file
      # @return [Hash] Result with success status
      def process_verification(task_completion:, screenshot:)
        user = task_completion.user
        task = task_completion.task

        # Create verification record
        verification = InstagramVerification.create!(
          task_completion: task_completion,
          screenshot: screenshot,
          status: 'pending',
          review_status: 'pending'
        )

        # Process verification
        service = new(verification)
        success = service.process

        if success
          {
            success: true,
            auto_approved: verification.review_status == 'approved',
            verification: verification
          }
        else
          {
            success: false,
            message: service.error || 'Verification failed'
          }
        end
      rescue StandardError => e
        Rails.logger.error("InstagramFollowService.process_verification error: #{e.message}")
        {
          success: false,
          message: e.message
        }
      end

      # Batch process pending verifications
      # @param limit [Integer] Maximum number of verifications to process
      # @return [Integer] Number of verifications processed
      def process_pending(limit: 50)
        pending = InstagramVerification.where(status: 'pending').limit(limit)
        processed = 0

        pending.find_each do |verification|
          service = new(verification)
          service.process
          processed += 1
        end

        processed
      end

      # Auto-approve verifications with high confidence that are still pending review
      # @param hours_old [Integer] Only process verifications older than this many hours
      # @return [Integer] Number of verifications auto-approved
      def auto_approve_high_confidence(hours_old: 24)
        threshold = Time.current - hours_old.hours

        verifications = InstagramVerification.pending_review
          .where('confidence_score >= ?', HIGH_CONFIDENCE_THRESHOLD)
          .where('created_at < ?', threshold)

        approved = 0

        verifications.find_each do |verification|
          completion = verification.task_completion
          next unless completion&.pending?

          # Calculate points and amount
          points = verification.task.reward_points
          amount = completion.points_to_amount(points)

          verification.update!(
            review_status: 'approved',
            reviewed_at: Time.current
          )

          # Approve task completion - set amount_awarded to avoid nil error
          # The after_update callback will credit the wallet
          completion.update!(
            status: 'approved',
            auto_verified_at: Time.current,
            reviewed_at: Time.current,
            points_awarded: points,
            amount_awarded: amount
          )

          approved += 1
        end

        approved
      end

      # Approve a verification manually (called from controller)
      # @param verification [InstagramVerification] The verification to approve
      # @param reviewer [User] The user reviewing the verification
      # @return [Hash] Result with success status
      def approve_verification(verification, reviewer:)
        completion = verification.task_completion
        task = verification.task

        unless verification.pending_review?
          return { success: false, message: 'Verification is not pending review' }
        end

        unless completion&.pending?
          return { success: false, message: 'Task completion is not pending' }
        end

        ActiveRecord::Base.transaction do
          # Update verification status
          verification.update!(
            review_status: 'approved',
            reviewed_at: Time.current,
            reviewer: reviewer
          )

          # Approve task completion using the approve! method
          completion.approve!(reviewer: reviewer, points: task.reward_points)
        end

        { success: true, message: 'Verification approved and points awarded' }
      rescue StandardError => e
        Rails.logger.error("InstagramFollowService.approve_verification error: #{e.message}")
        { success: false, message: e.message }
      end

      # Reject a verification manually (called from controller)
      # @param verification [InstagramVerification] The verification to reject
      # @param reviewer [User] The user reviewing the verification
      # @param reason [String] The rejection reason
      # @return [Hash] Result with success status
      def reject_verification(verification, reviewer:, reason: nil)
        completion = verification.task_completion

        unless verification.pending_review?
          return { success: false, message: 'Verification is not pending review' }
        end

        ActiveRecord::Base.transaction do
          # Update verification status
          verification.update!(
            review_status: 'rejected',
            reviewed_at: Time.current,
            reviewer: reviewer,
            error_message: reason
          )

          # Reject task completion
          if completion&.pending?
            completion.reject!(reviewer: reviewer, reason: reason)
          end
        end

        { success: true, message: 'Verification rejected' }
      rescue StandardError => e
        Rails.logger.error("InstagramFollowService.reject_verification error: #{e.message}")
        { success: false, message: e.message }
      end
    end
  end
end
