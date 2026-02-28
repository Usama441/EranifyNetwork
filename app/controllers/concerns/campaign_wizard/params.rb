# frozen_string_literal: true

module CampaignWizard
  # Strong parameters concern for campaign wizard
  # Contains only params methods - no business logic
  module Params
    extend ActiveSupport::Concern

    # Platform step params
    def platform_params
      params.permit(:platform)
    end

    # Task type step params
    def task_type_params
      params.permit(task_types: [])
    end

    # Details step params
    def details_params
      params.permit(:title, :link, :cover_image_url, :instructions)
    end

    # Timing step params
    def timing_params
      params.permit(:start_date, :end_date)
    end

    # Audience step params
    def audience_params
      params.permit(:total_users, :daily_limit)
    end

    # Verification step params
    def verification_params
      params.permit(:proof_required, :proof_type, :manual_approval)
    end

    # Single entry point - returns permitted params for the given step
    # @param step [Symbol] the wizard step name
    # @return [ActionController::Parameters] permitted params for the step
    def step_params(step)
      case step
      when :platform
        platform_params
      when :task_type
        task_type_params
      when :details
        details_params
      when :timing
        timing_params
      when :audience
        audience_params
      when :verification
        verification_params
      else
        {}
      end
    end

    # Legacy method - returns all permitted params (for backwards compatibility)
    def campaign_step_params
      params.permit(
        :platform,
        :title,
        :link,
        :instructions,
        :cover_image_url,
        :total_users,
        :daily_limit,
        :start_date,
        :end_date,
        :proof_required,
        :proof_type,
        :manual_approval,
        task_types: []
      )
    end
  end
end