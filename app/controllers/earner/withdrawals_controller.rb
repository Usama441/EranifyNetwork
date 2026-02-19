class Earner::WithdrawalsController < Earner::BaseController
  def new
    @balance = 1_245
    @min_withdrawal = 2_000
    @payment_methods = [
      { id: 'jazzcash', name: 'JazzCash', icon: 'jazzcash.png' },
      { id: 'easypaisa', name: 'Easypaisa', icon: 'easypaisa.png' },
      { id: 'bank', name: 'Bank Transfer', icon: 'bank.jpg' },
      { id: 'usdt', name: 'USDT (TRC20)', icon: 'usdt.png' }
    ]
  end

  def create
    # Placeholder for withdrawal creation
    redirect_to earner_wallet_path, notice: 'Withdrawal request submitted successfully!'
  end
end