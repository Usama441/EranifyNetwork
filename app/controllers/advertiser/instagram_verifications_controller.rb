# frozen_string_literal: true

class Advertiser::InstagramVerificationsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_advertiser!
  before_action :set_verification, only: [:show, :approve, :reject]
  before_action :authorize_verification!

  layout 'advertiser_dashboard'

  # GET /advertiser/instagram_verifications
  # List pending reviews for current advertiser
  def index
    page = (params[:page] || 1).to_i
    per_page = 20
    
    @pending_verifications = InstagramVerification.pending_review
      .joins(task_completion: :task)
      .where(tasks: { advertiser_id: current_user.id })
      .includes(task_completion: [:user, :task])
      .order(created_at: :desc)
      .offset((page - 1) * per_page)
      .limit(per_page)

    total_count = InstagramVerification.pending_review
      .joins(task_completion: :task)
      .where(tasks: { advertiser_id: current_user.id })
      .count

    @stats = {
      pending_count: total_count,
      auto_approved_today: InstagramVerification.verified
        .joins(task_completion: :task)
        .where(tasks: { advertiser_id: current_user.id })
        .where('instagram_verifications.updated_at > ?', 24.hours.ago)
        .count,
      rejected_today: InstagramVerification.failed
        .joins(task_completion: :task)
        .where(tasks: { advertiser_id: current_user.id })
        .where('instagram_verifications.updated_at > ?', 24.hours.ago)
        .count
    }
  end

  # GET /advertiser/instagram_verifications/:id
  # Show verification details for review
  def show
    respond_to do |format|
      format.html
      format.json do
        render json: {
          verification: @verification.as_json(
            include: {
              task_completion: {
                include: {
                  user: { only: [:id, :username, :email] },
                  task: { only: [:id, :title, :target_instagram_username] }
                }
              }
            }
          )
        }
      end
    end
  end

  # POST /advertiser/instagram_verifications/:id/approve
  # Approve a pending verification
  def approve
    result = Verification::InstagramFollowService.approve_verification(
      @verification,
      reviewer: current_user
    )

    if result[:success]
      respond_to do |format|
        format.html do
          redirect_to advertiser_instagram_verifications_path,
            notice: "Verification approved. Points awarded to user."
        end
        format.json { render json: { success: true, message: result[:message] } }
      end
    else
      respond_to do |format|
        format.html do
          redirect_to advertiser_instagram_verifications_path,
            alert: result[:message]
        end
        format.json { render json: { success: false, error: result[:message] }, status: :unprocessable_entity }
      end
    end
  end

  # POST /advertiser/instagram_verifications/:id/reject
  # Reject a pending verification
  def reject
    reason = params[:reason] || 'Manual rejection by advertiser'

    result = Verification::InstagramFollowService.reject_verification(
      @verification,
      reviewer: current_user,
      reason: reason
    )

    if result[:success]
      respond_to do |format|
        format.html do
          redirect_to advertiser_instagram_verifications_path,
            notice: "Verification rejected."
        end
        format.json { render json: { success: true, message: result[:message] } }
      end
    else
      respond_to do |format|
        format.html do
          redirect_to advertiser_instagram_verifications_path,
            alert: result[:message]
        end
        format.json { render json: { success: false, error: result[:message] }, status: :unprocessable_entity }
      end
    end
  end

  private

  def ensure_advertiser!
    return if current_user.advertiser? || current_user.admin?

    redirect_to root_path, alert: 'Access denied.'
  end

  def set_verification
    @verification = InstagramVerification
      .joins(task_completion: :task)
      .where(tasks: { advertiser_id: current_user.id })
      .find(params[:id])
  end

  def authorize_verification!
    authorize @verification || InstagramVerification, policy_class: InstagramVerificationPolicy
  end
end