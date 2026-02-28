class Earner::KycsController < Earner::BaseController
  before_action :get_or_create_kyc, only: [:new, :create, :edit, :update]
  before_action :require_kyc_not_approved, only: [:new, :create, :edit, :update]
  before_action :require_kyc_editable, only: [:edit, :update]
  
  # Show KYC status
  def show
    @kyc = current_user.kyc
    authorize @kyc if @kyc.present?
  end
  
  # New KYC form
  def new
    @kyc = current_user.kyc || current_user.build_kyc
    authorize @kyc
  end
  
  # Create KYC submission
  def create
    @kyc = current_user.build_kyc(kyc_params)
    @kyc.status = 'not_submitted'
    authorize @kyc
    
    # First validate everything including images (with submit_for_review context)
    unless @kyc.valid?(:submit_for_review)
      render :new, status: :unprocessable_entity
      return
    end
    
    # Now safe to save and submit
    if @kyc.save && @kyc.submit_for_review!
      # Send confirmation email
      KycMailer.kyc_submitted(current_user).deliver_later
      
      redirect_to earner_kyc_path, notice: 'KYC submitted successfully! We will review your documents shortly.'
    else
      render :new, status: :unprocessable_entity
    end
  end
  
  # Edit KYC form
  def edit
    @kyc = current_user.kyc
    authorize @kyc
  end
  
  # Update KYC submission
  def update
    @kyc = current_user.kyc
    authorize @kyc
    
    # If resubmitting after rejection, validate with submit_for_review context
    if @kyc.rejected?
      @kyc.assign_attributes(kyc_params)
      
      unless @kyc.valid?(:submit_for_review)
        render :edit, status: :unprocessable_entity
        return
      end
      
      if @kyc.save && @kyc.submit_for_review!
        KycMailer.kyc_submitted(current_user).deliver_later
        redirect_to earner_kyc_path, notice: 'KYC resubmitted successfully! We will review your updated documents.'
      else
        render :edit, status: :unprocessable_entity
      end
    else
      if @kyc.update(kyc_params)
        redirect_to earner_kyc_path, notice: 'KYC updated successfully.'
      else
        render :edit, status: :unprocessable_entity
      end
    end
  end
  
  private
  
  def get_or_create_kyc
    @kyc = current_user.kyc || current_user.build_kyc
  end
  
  def require_kyc_not_approved
    if current_user.kyc_approved?
      redirect_to earner_kyc_path, notice: 'Your KYC is already approved.'
    end
  end
  
  def require_kyc_editable
    # Can only edit if not approved or if rejected
    if @kyc.approved?
      redirect_to earner_kyc_path, alert: 'Approved KYC cannot be edited.'
    end
  end
  
  def kyc_params
    params.require(:kyc).permit(
      # Identity Details
      :full_name, :father_name, :cnic_number, :date_of_birth, :mobile_number,
      # Address Details
      :address, :city, :province, :postal_code, :country,
      # Payment Details
      :payment_method, :account_title, :account_number, :iban,
      # Images
      :cnic_front, :cnic_back, :selfie_with_cnic
    )
  end
end