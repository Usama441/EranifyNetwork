# frozen_string_literal: true

module Campaign
  # Validates wizard steps - stateless service with single entry point
  # DB validations are handled here, simple validations can stay in controller
  class StepValidator
    # Single entry point for all step validations
    # @param step [Symbol] the wizard step name
    # @param params [ActionController::Parameters] permitted params for the step
    # @param session [ActionDispatch::Request::Session] session for cross-step validation
    # @return [Array<String>] array of error messages, empty if valid
    def self.validate(step, params, session = {})
      case step
      when :platform
        validate_platform(params[:platform])
      when :task_type
        validate_task_types(params[:task_types], session[:campaign_platform])
      when :details
        validate_details(params)
      when :timing
        validate_timing(params)
      when :audience
        validate_audience(params)
      when :verification
        validate_verification(params)
      else
        []
      end
    end

    private

    # Platform validation - DB check for valid platform
    def self.validate_platform(platform)
      errors = []

      if platform.blank?
        errors << 'Please select a platform'
      elsif !Platform.exists?(name: platform)
        errors << 'Invalid platform selected'
      end

      errors
    end

    # Task types validation - DB check for platform compatibility
    def self.validate_task_types(task_types, platform_name)
      errors = []
      task_types ||= []

      if task_types.empty?
        errors << 'Please select at least one task type'
      end

      # Validate task types are allowed for the selected platform
      if platform_name.present? && task_types.any?
        allowed = CostCalculator.allowed_task_types_for(platform_name)
        invalid = task_types - allowed

        if invalid.any?
          errors << "Invalid task types for this platform: #{invalid.join(', ')}"
        end
      end

      errors
    end

    # Details validation - title, link, instructions
    def self.validate_details(params)
      errors = []

      # Title validation
      if params[:title].blank?
        errors << 'Campaign title is required'
      elsif params[:title].length < 3
        errors << 'Title must be at least 3 characters'
      elsif params[:title].length > 100
        errors << 'Title must be less than 100 characters'
      end

      # Link validation
      if params[:link].blank?
        errors << 'Campaign link is required'
      elsif !valid_url?(params[:link])
        errors << 'Please enter a valid URL'
      end

      # Instructions validation
      if params[:instructions].present? && params[:instructions].length > 1000
        errors << 'Instructions must be less than 1000 characters'
      end

      errors
    end

    # Timing validation - timezone safe date parsing
    def self.validate_timing(params)
      errors = []
      return errors if params[:start_date].blank? && params[:end_date].blank?

      # Use timezone-safe parsing
      start_date = parse_date(params[:start_date])
      end_date = parse_date(params[:end_date])

      if params[:start_date].present? && start_date.nil?
        errors << 'Invalid start date format'
      end

      if params[:end_date].present? && end_date.nil?
        errors << 'Invalid end date format'
      end

      return errors if errors.any?

      if start_date && end_date
        if end_date < start_date
          errors << 'End date cannot be before start date'
        end

        if start_date < Date.current
          errors << 'Start date cannot be in the past'
        end
      end

      errors
    end

    # Audience validation - total users and daily limit
    def self.validate_audience(params)
      errors = []

      total_users = params[:total_users].to_i
      daily_limit = params[:daily_limit].present? ? params[:daily_limit].to_i : 0

      if total_users < 1
        errors << 'Total users must be at least 1'
      elsif total_users > 10_000
        errors << 'Total users cannot exceed 10,000'
      end

      if daily_limit > 0 && daily_limit > total_users
        errors << 'Daily limit cannot exceed total users'
      end

      errors
    end

    # Verification validation - optional step
    def self.validate_verification(_params)
      # Verification step has optional fields
      # Could add validation for proof_type if proof_required is true
      []
    end

    # URL validation helper
    def self.valid_url?(url)
      return false if url.blank?

      uri = URI.parse(url.strip)
      uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)
    rescue URI::InvalidURIError
      false
    end

    # Timezone-safe date parsing
    def self.parse_date(date_string)
      return nil if date_string.blank?

      Time.zone.parse(date_string.to_s)&.to_date
    rescue ArgumentError
      nil
    end
  end
end