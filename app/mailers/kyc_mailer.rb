class KycMailer < ApplicationMailer
  default from: 'noreply@earnyfy.com'
  
  # KYC Approved Email
  def kyc_approved(user)
    @user = user
    @kyc = user.kyc
    
    mail(
      to: @user.email,
      subject: 'KYC Verification Approved - Earnyfy'
    )
  end
  
  # KYC Rejected Email
  def kyc_rejected(user)
    @user = user
    @kyc = user.kyc
    @rejection_reason = @kyc&.rejection_reason
    
    mail(
      to: @user.email,
      subject: 'KYC Verification Update - Earnyfy'
    )
  end
  
  # KYC Submitted Confirmation
  def kyc_submitted(user)
    @user = user
    @kyc = user.kyc
    
    mail(
      to: @user.email,
      subject: 'KYC Submitted Successfully - Earnyfy'
    )
  end
  
  # KYC Expiry Reminder
  def kyc_expiry_reminder(user)
    @user = user
    @kyc = user.kyc
    @days_remaining = @kyc&.days_until_expiry
    
    mail(
      to: @user.email,
      subject: 'KYC Verification Expiring Soon - Earnyfy'
    )
  end
end