# frozen_string_literal: true

module Campaign
  # Struct to hold campaign data with keyword initialization
  CampaignData = Struct.new(
    :platform, :task_types, :title, :link, :instructions,
    :total_users, :daily_limit, :start_date, :end_date,
    :proof_required, :proof_type, :manual_approval, :cover_image_url,
    keyword_init: true
  )

  # Manages campaign session data for the wizard
  # Handles reading/writing session data and building CampaignData structs
  class SessionManager
    # Session keys mapping
    SESSION_KEYS = {
      platform: :campaign_platform,
      task_types: :campaign_task_types,
      title: :campaign_title,
      link: :campaign_link,
      instructions: :campaign_instructions,
      total_users: :campaign_total_users,
      daily_limit: :campaign_daily_limit,
      start_date: :campaign_start_date,
      end_date: :campaign_end_date,
      proof_required: :campaign_proof_required,
      proof_type: :campaign_proof_type,
      manual_approval: :campaign_manual_approval,
      cover_image_url: :campaign_cover_image_url
    }.freeze

    # Build CampaignData struct from session
    # @param session [ActionDispatch::Request::Session] Rails session object
    # @return [CampaignData] struct with campaign data
    def self.build(session)
      CampaignData.new(
        platform: session[:campaign_platform],
        task_types: session[:campaign_task_types] || [],
        title: session[:campaign_title],
        link: session[:campaign_link],
        instructions: session[:campaign_instructions],
        total_users: session[:campaign_total_users],
        daily_limit: session[:campaign_daily_limit],
        start_date: session[:campaign_start_date],
        end_date: session[:campaign_end_date],
        proof_required: session[:campaign_proof_required],
        proof_type: session[:campaign_proof_type],
        manual_approval: session[:campaign_manual_approval],
        cover_image_url: session[:campaign_cover_image_url]
      )
    end

    # Save step data to session
    # @param session [ActionDispatch::Request::Session] Rails session object
    # @param step [Symbol] current wizard step
    # @param params [ActionController::Parameters] permitted params for the step
    def self.save(session, step, params)
      case step
      when :platform
        session[:campaign_platform] = params[:platform]
      when :task_type
        session[:campaign_task_types] = params[:task_types]
      when :details
        session[:campaign_title] = params[:title]
        session[:campaign_link] = params[:link]
        session[:campaign_instructions] = params[:instructions]
        session[:campaign_cover_image_url] = params[:cover_image_url]
      when :timing
        session[:campaign_start_date] = params[:start_date]
        session[:campaign_end_date] = params[:end_date]
      when :audience
        session[:campaign_total_users] = params[:total_users]
        session[:campaign_daily_limit] = params[:daily_limit]
      when :verification
        session[:campaign_proof_required] = params[:proof_required]
        session[:campaign_proof_type] = params[:proof_type]
        session[:campaign_manual_approval] = params[:manual_approval]
      end
    end

    # Clear all campaign data from session
    # @param session [ActionDispatch::Request::Session] Rails session object
    def self.clear(session)
      SESSION_KEYS.each_value { |key| session.delete(key) }
    end

    # Get specific value from session
    # @param session [ActionDispatch::Request::Session] Rails session object
    # @param key [Symbol] the key to retrieve
    def self.get(session, key)
      session_key = SESSION_KEYS[key]
      session[session_key] if session_key
    end

    # Set specific value in session
    # @param session [ActionDispatch::Request::Session] Rails session object
    # @param key [Symbol] the key to set
    # @param value [Object] the value to store
    def self.set(session, key, value)
      session_key = SESSION_KEYS[key]
      session[session_key] = value if session_key
    end
  end
end