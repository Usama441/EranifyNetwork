class Earner::WithdrawalsController < Earner::BaseController
  before_action :check_withdrawal_requirements, only: [:new, :create]
  
  def new
    @balance = current_user.balance
    @min_withdrawal = SystemSetting.minimum_withdrawal_amount
    @withdrawal = current_user.withdrawals.build
    @payment_methods = load_payment_methods
    @recent_withdrawals = current_user.withdrawals.recent.limit(3)
  end

  def create
    @withdrawal = current_user.withdrawals.build(withdrawal_params)
    
    if @withdrawal.save
      redirect_to earner_wallet_path, notice: "Withdrawal request of Rs. #{@withdrawal.amount} submitted successfully! It will be processed within 24-48 hours."
    else
      @balance = current_user.balance
      @min_withdrawal = SystemSetting.minimum_withdrawal_amount
      @payment_methods = load_payment_methods
      @recent_withdrawals = current_user.withdrawals.recent.limit(3)
      render :new, status: :unprocessable_entity
    end
  end

  private

  def withdrawal_params
    params.require(:withdrawal).permit(:amount, :payment_method, payment_details: {})
  end

  def load_payment_methods
    [
      { id: 'jazzcash', name: 'JazzCash', icon: 'jazzcash.png', fields: ['account_number'] },
      { id: 'easypaisa', name: 'Easypaisa', icon: 'easypaisa.png', fields: ['account_number'] },
      { id: 'bank', name: 'Bank Transfer', icon: 'bank.jpg', fields: ['bank_name', 'account_number', 'account_title'] },
      { id: 'usdt', name: 'USDT (TRC20)', icon: 'usdt.png', fields: ['wallet_address'] }
    ]
  end
  
  def check_withdrawal_requirements
    # Check if user has KYC approved
    unless current_user.kyc_approved?
      redirect_to earner_kyc_path, alert: "Please complete your KYC verification before making a withdrawal."
      return
    end
    
    # Check if user has sufficient balance
    min_amount = SystemSetting.minimum_withdrawal_amount
    if current_user.balance < min_amount
      redirect_to earner_wallet_path, alert: "Minimum withdrawal amount is Rs. #{min_amount}. Your current balance is Rs. #{current_user.balance}."
      return
    end
  end
end
