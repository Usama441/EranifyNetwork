class Admin::KycsController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin
  before_action :set_kyc, only: [:show, :approve, :reject]
  
  # List all KYC submissions
  def index
    @status = params[:status] || 'pending_review'
    @kycs = Kyc.where(status: @status)
               .includes(:user)
               .order(created_at: :desc)
               .page(params[:page])
               .per(20)
    
    # Stats for sidebar
    @stats = {
      pending: Kyc.pending_review.count,
      approved: Kyc.approved.count,
      rejected: Kyc.rejected.count,
      total: Kyc.count
    }
  end
  
  # Show single KYC details
  def show
    @user = @kyc.user
  end
  
  # Approve KYC
  def approve
    if @kyc.approve!(current_user, notes: params[:admin_notes])
      # Send approval email
      KycMailer.kyc_approved(@kyc.user).deliver_later
      
      redirect_to admin_kycs_path(status: 'pending_review'), notice: "KYC for #{@kyc.full_name} has been approved."
    else
      redirect_to admin_kyc_path(@kyc), alert: 'Unable to approve KYC. Please try again.'
    end
  end
  
  # Reject KYC
  def reject
    reason = params[:rejection_reason]
    
    if reason.blank?
      redirect_to admin_kyc_path(@kyc), alert: 'Please provide a reason for rejection.'
      return
    end
    
    if @kyc.reject!(current_user, reason: reason, notes: params[:admin_notes])
      # Send rejection email
      KycMailer.kyc_rejected(@kyc.user).deliver_later
      
      redirect_to admin_kycs_path(status: 'pending_review'), notice: "KYC for #{@kyc.full_name} has been rejected."
    else
      redirect_to admin_kyc_path(@kyc), alert: 'Unable to reject KYC. Please try again.'
    end
  end
  
  private
  
  def set_kyc
    @kyc = Kyc.find(params[:id])
  end
  
  def require_admin
    unless current_user&.admin?
      redirect_to root_path, alert: 'Access denied. Admin privileges required.'
    end
  end
end