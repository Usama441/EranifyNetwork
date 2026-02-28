class Advertiser::CampaignsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_advertiser!
  before_action :set_campaign, only: [:show, :edit, :update, :pause, :activate, :destroy]
  layout 'advertiser_dashboard'

  def index
    @status = params[:status] || 'all'
    @page = (params[:page] || 1).to_i
    per_page = 10
    
    tasks = Task.where(advertiser: current_user)
    tasks = tasks.where(status: @status) if @status != 'all'
    
    @total_count = tasks.count
    @total_pages = (@total_count.to_f / per_page).ceil
    
    @campaigns = tasks.order(created_at: :desc)
                      .offset((@page - 1) * per_page)
                      .limit(per_page)
                      .map { |task| campaign_to_hash(task) }
    
    @stats = campaigns_stats
  end

  def show
    @completions = @campaign.task_completions.includes(:user).order(created_at: :desc).limit(20)
    @stats = campaign_performance_stats
    @campaign = campaign_to_hash(@campaign)
  end

  def new
    redirect_to advertiser_campaign_wizard_path(:platform)
  end

  def edit
    @platforms = Platform.active.order(:name)
    @stats = campaign_performance_stats
  end

  def update
    # Convert proof_required to boolean
    params_data = campaign_params
    params_data[:proof_required] = params_data[:proof_required] == '1' if params_data[:proof_required].present?
    
    if @campaign.update(params_data)
      redirect_to advertiser_campaign_path(@campaign), notice: 'Campaign updated successfully!'
    else
      @platforms = Platform.active.order(:name)
      @stats = campaign_performance_stats
      render :edit, status: :unprocessable_entity
    end
  end

  def pause
    @campaign.update!(status: 'paused')
    redirect_to advertiser_campaigns_path, notice: 'Campaign paused successfully!'
  end

  def activate
    @campaign.update!(status: 'active')
    redirect_to advertiser_campaigns_path, notice: 'Campaign activated successfully!'
  end

  def destroy
    @campaign.destroy
    redirect_to advertiser_campaigns_path, notice: 'Campaign deleted successfully!'
  end

  private

  def ensure_advertiser!
    unless current_user.advertiser? || current_user.admin?
      redirect_to root_path, alert: 'Access denied.'
    end
  end

  def set_campaign
    @campaign = Task.where(advertiser: current_user).find(params[:id])
  end

  def campaigns_stats
    tasks = Task.where(advertiser: current_user)
    {
      total: tasks.count,
      active: tasks.where(status: 'active').count,
      paused: tasks.where(status: 'paused').count,
      completed: tasks.where(status: 'completed').count
    }
  end

  def campaign_to_hash(task)
    completions = task.task_completions.count
    {
      id: task.id,
      name: task.title,
      status: task.status,
      budget: task.total_budget || 0,
      spent: task.total_budget.to_f * (completions.to_f / [task.max_users || 1, 1].max),
      views: completions,
      clicks: task.task_completions.where(status: 'approved').count,
      conversions: task.task_completions.where(status: 'approved').count,
      start_date: task.start_date,
      end_date: task.end_date
    }
  end

  def campaign_performance_stats
    completions = @campaign.task_completions
    approved_count = completions.where(status: 'approved').count
    total_completions = completions.count
    
    # Calculate views as total completions (since views_count column doesn't exist)
    views = total_completions
    
    {
      views: views,
      clicks: approved_count,
      conversions: approved_count,
      spend: @campaign.total_budget || 0,
      ctr: views > 0 ? ((approved_count.to_f / views) * 100).round(2) : 0,
      pending: completions.where(status: 'pending').count,
      approved: approved_count,
      rejected: completions.where(status: 'rejected').count
    }
  end

  def campaign_params
    params.require(:task).permit(
      :title, :description, :instructions, :status,
      :start_date, :end_date, :daily_limit, :total_budget,
      :max_users, :manual_approval, :proof_required, :proof_type,
      :cover_image_url
    )
  end
end