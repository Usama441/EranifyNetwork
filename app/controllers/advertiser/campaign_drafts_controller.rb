class Advertiser::CampaignDraftsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_advertiser!
  before_action :set_draft, only: [:show, :resume, :destroy]
  
  layout 'advertiser_dashboard'

  # GET /advertiser/campaigns/drafts
  def index
    @drafts = CampaignDraft.for_user(current_user)
    @drafts_count = @drafts.count
    
    # Cleanup expired drafts
    CampaignDraft.cleanup_expired!
  end

  # GET /advertiser/campaigns/drafts/:id
  def show
    respond_to do |format|
      format.html { render partial: 'draft_card', locals: { draft: @draft } }
      format.json { render json: @draft }
    end
  end

  # POST /advertiser/campaigns/drafts
  def create
    @draft = CampaignDraft.create_from_session(
      current_user, 
      session, 
      params[:current_step]
    )
    
    if @draft.persisted?
      # Clear the campaign session data
      clear_campaign_session
      
      render json: { 
        success: true, 
        draft_id: @draft.id,
        message: 'Draft saved successfully!' 
      }
    else
      render json: { 
        success: false, 
        errors: @draft.errors.full_messages 
      }, status: :unprocessable_entity
    end
  end

  # POST /advertiser/campaigns/drafts/:id/resume
  def resume
    # Restore session from draft
    @draft.restore_to_session(session)
    
    # Redirect to the wizard at the saved step
    redirect_to "/advertiser/campaign_wizard/#{@draft.current_step || 'platform'}"
  end

  # DELETE /advertiser/campaigns/drafts/:id
  def destroy
    @draft.destroy
    
    respond_to do |format|
      format.html { redirect_to advertiser_campaign_drafts_path, notice: 'Draft deleted successfully!' }
      format.json { render json: { success: true, message: 'Draft deleted!' } }
    end
  end

  # POST /advertiser/campaigns/drafts/discard_current
  def discard_current
    clear_campaign_session
    
    render json: { 
      success: true, 
      message: 'Campaign data cleared!' 
    }
  end

  # GET /advertiser/campaigns/drafts/check_session
  def check_session
    has_data = session[:campaign_platform].present? || 
               session[:campaign_title].present? ||
               session[:campaign_task_types].present?
    
    render json: { 
      has_draft_data: has_data,
      platform: session[:campaign_platform],
      title: session[:campaign_title]
    }
  end

  private

  def ensure_advertiser!
    unless current_user.advertiser? || current_user.admin?
      redirect_to root_path, alert: 'Access denied.'
    end
  end

  def set_draft
    @draft = CampaignDraft.where(user: current_user).find(params[:id])
  end

  def clear_campaign_session
    session.delete(:campaign_platform)
    session.delete(:campaign_task_types)
    session.delete(:campaign_title)
    session.delete(:campaign_link)
    session.delete(:campaign_instructions)
    session.delete(:campaign_total_users)
    session.delete(:campaign_daily_limit)
    session.delete(:campaign_target_country)
    session.delete(:campaign_start_date)
    session.delete(:campaign_end_date)
    session.delete(:campaign_proof_required)
    session.delete(:campaign_proof_type)
    session.delete(:campaign_manual_approval)
    session.delete(:campaign_cover_image_url)
  end
end