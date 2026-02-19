class VerificationMailer < ApplicationMailer
  def send_verification_code(user, code)
    @user = user
    @code = code
    
    mail(
      to: @user.email,
      subject: "Verify Your Email - EarnifyNetwork"
    )
  end
end
