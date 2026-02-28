# frozen_string_literal: true

class Advertiser::CampaignWizardController < ApplicationController
  include Wicked::Wizard
  include CampaignWizard::Params

  before_action :authenticate_user!
  before_action :ensure_advertiser!
  before_action :setup_campaign_data, only: %i[show update]
  skip_before_action :verify_authenticity_token, only: %i[check_video_embed fetch_video_data]

  layout 'advertiser_dashboard'

  steps :platform, :task_type, :details, :timing, :audience, :budget, :verification

  def show
    render_wizard
  end

  def update
    # Run step-specific validations
    errors = Campaign::StepValidator.validate(step, step_params(step), session)

    if errors.any?
      flash.now[:alert] = errors.join('. ')
      render_wizard and return
    end

    # Save step data to session
    Campaign::SessionManager.save(session, step, step_params(step))

    # Handle final step (verification)
    if step == :verification
      handle_campaign_creation
      return
    end

    redirect_to wizard_path(next_step)
  end

  # ============================================
  # YOUTUBE VIDEO DATA FETCHING (AJAX)
  # ============================================

  # POST /advertiser/campaign_wizard/check_video_embed
  def check_video_embed
    video_url = params[:url]
    video_id = PlatformPreviewService.extract_youtube_id(video_url)

    unless video_id
      return render json: {
        success: false,
        error: 'Invalid YouTube URL',
        code: 'INVALID_URL'
      }, status: :unprocessable_entity
    end

    # Fetch video data from YouTube
    data = PlatformPreviewService.fetch_youtube_video_data(video_id)

    unless data[:success]
      return render json: {
        success: false,
        error: data[:error] || 'Failed to fetch video data',
        code: 'FETCH_ERROR'
      }, status: :unprocessable_entity
    end

    # Check if video is embeddable
    # YouTube API doesn't directly provide embed status, so we check via oEmbed
    embeddable = check_youtube_embed_permission(video_id)

    render json: {
      success: true,
      video_id: video_id,
      embeddable: embeddable,
      title: data[:title],
      duration: data[:duration_formatted],
      duration_seconds: data[:duration_seconds],
      thumbnail: data[:thumbnail]
    }
  rescue => e
    Rails.logger.error("Video embed check error: #{e.message}")
    render json: {
      success: false,
      error: 'An unexpected error occurred',
      code: 'UNEXPECTED_ERROR'
    }, status: :internal_server_error
  end

  # POST /advertiser/campaign_wizard/fetch_video_data
  def fetch_video_data
    video_url = params[:url]
    video_id = PlatformPreviewService.extract_youtube_id(video_url)

    unless video_id
      return render json: {
        success: false,
        error: 'Invalid YouTube URL',
        code: 'INVALID_URL'
      }, status: :unprocessable_entity
    end

    data = PlatformPreviewService.fetch_youtube_video_data(video_id)

    if data[:success]
      # Add additional data for campaign creation
      data[:points_suggestion] = data[:suggested_points]
      render json: data, status: :ok
    else
      render json: data, status: :unprocessable_entity
    end
  rescue => e
    Rails.logger.error("Video data fetch error: #{e.message}")
    render json: {
      success: false,
      error: 'An unexpected error occurred',
      code: 'UNEXPECTED_ERROR'
    }, status: :internal_server_error
  end

  private

  # ============================================
  # AUTHENTICATION & AUTHORIZATION
  # ============================================

  def ensure_advertiser!
    return if current_user.advertiser? || current_user.admin?

    redirect_to root_path, alert: 'Access denied.'
  end

  # ============================================
  # CAMPAIGN CREATION
  # ============================================

  def handle_campaign_creation
    result = Campaign::TaskCreatorService.call(current_user, session)

    if result[:success]
      Campaign::SessionManager.clear(session)
      redirect_to advertiser_campaigns_path, notice: result[:message]
    else
      redirect_to wizard_path(:verification), alert: result[:message]
    end
  end

  # ============================================
  # SETUP & DATA LOADING
  # ============================================

  def setup_campaign_data
    @campaign = Campaign::SessionManager.build(session)

    # Set individual instance variables for backward compatibility with views
    @platform = @campaign.platform
    @task_types = @campaign.task_types
    @title = @campaign.title
    @link = @campaign.link
    @instructions = @campaign.instructions
    @total_users = @campaign.total_users
    @daily_limit = @campaign.daily_limit
    @start_date = @campaign.start_date
    @end_date = @campaign.end_date
    @proof_required = @campaign.proof_required
    @proof_type = @campaign.proof_type
    @manual_approval = @campaign.manual_approval
    @cover_image_url = @campaign.cover_image_url

    # Load cost-related data
    @cost_rates = Campaign::CostCalculator.cost_rates
    @cost_rate = Campaign::CostCalculator.cost_rate_for(@campaign.task_types)
    @total_budget = Campaign::CostCalculator.total_budget(@campaign.task_types, @campaign.total_users)
    @current_balance = current_user.wallet&.balance || 0

    # Load platform data
    @platform_data = PlatformPreviewService.get_platform_data(@campaign.platform)
    @allowed_task_types = Campaign::CostCalculator.allowed_task_types_for(@campaign.platform)

    # Auto-calculate daily limit if dates are set
    auto_calculate_daily_limit

    # YouTube-specific data
    setup_youtube_data if @campaign.platform == 'youtube'
  end

  def auto_calculate_daily_limit
    return unless @campaign.start_date.present? && @campaign.end_date.present? &&
                  @campaign.total_users.present? && @campaign.daily_limit.blank?

    @daily_limit = Campaign::CostCalculator.daily_limit(
      @campaign.total_users,
      @campaign.start_date,
      @campaign.end_date
    )
  end

  def setup_youtube_data
    return unless @campaign.link.present?

    @youtube_video_id = PlatformPreviewService.extract_youtube_id(@campaign.link)
    return unless @youtube_video_id

    @youtube_thumbnail = PlatformPreviewService.youtube_thumbnail(@youtube_video_id)
    @youtube_embed_url = PlatformPreviewService.youtube_embed_url(@youtube_video_id)

    # Auto-populate cover_image_url from YouTube thumbnail
    @campaign.cover_image_url ||= @youtube_thumbnail

    # Fetch full video data for video verification info (only for YouTube + video_view)
    is_youtube_video = @campaign.task_types.any? { |t| t.to_s.include?('video') || t.to_s == 'video_view' }
    if is_youtube_video
      @video_data = PlatformPreviewService.fetch_youtube_video_data(@youtube_video_id)
    end
  end

  # Check if YouTube video allows embedding via oEmbed
  def check_youtube_embed_permission(video_id)
    require 'net/http'
    require 'json'
    
    oembed_url = "https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=#{video_id}&format=json"
    
    uri = URI(oembed_url)
    response = Net::HTTP.get_response(uri)
    
    # If oEmbed returns 200, video is embeddable
    # If 401/403, video doesn't allow embedding
    response.code == '200'
  rescue => e
    Rails.logger.warn("YouTube oEmbed check failed: #{e.message}")
    # Default to true if check fails - let the user proceed
    true
  end
end
