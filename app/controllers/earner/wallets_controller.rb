class Earner::WalletsController < Earner::BaseController
  def show
    load_wallet_data
    load_performance_stats
    load_withdraw_stats
    load_lifetime_stats
    load_transactions
  end

  private

  def load_wallet_data
    wallet = current_user.wallet
    
    # Card Info
    @card_number = masked_card_number(wallet&.card_number)
    @card_expiry = wallet&.card_expiry || 'N/A'
    @card_cvv = '***'
    @card_holder = current_user.full_name.presence || 'User Name'
    
    # Balances
    @balance = wallet&.balance || 0
    @available_to_withdraw = @balance
    @locked_points = wallet&.locked_balance || 0
    @pending_points = wallet&.pending_balance || 0
    @total_points = wallet&.total_points || 0
  end

  def load_performance_stats
    completions = current_user.task_completions.approved
    
    @today_earnings = completions.where('reviewed_at >= ?', Time.current.beginning_of_day).sum(:points_awarded)
    @this_month_earnings = completions.where('reviewed_at >= ?', Time.current.beginning_of_month).sum(:points_awarded)
    
    # Best day
    best_day = completions.group('DATE(reviewed_at)').order('sum_points_awarded DESC').limit(1).sum(:points_awarded).first
    @best_day_earnings = best_day&.last || 0
    @best_day_date = best_day&.first&.strftime('%b %d, %Y') || 'N/A'
    
    @total_tasks_completed = completions.count
    @avg_per_task = @total_tasks_completed > 0 ? (current_user.balance / @total_tasks_completed).round(2) : 0
  end

  def load_withdraw_stats
    withdrawals = current_user.withdrawals
    
    @total_withdrawn = withdrawals.completed.sum(:amount)
    @processing_withdrawals = withdrawals.where(status: 'processing').sum(:amount)
    
    total_withdrawals = withdrawals.count
    successful_withdrawals = withdrawals.completed.count
    @withdraw_success_rate = total_withdrawals > 0 ? ((successful_withdrawals.to_f / total_withdrawals) * 100).round(1) : 100
    
    @min_withdraw = SystemSetting.minimum_withdrawal_amount
    @next_withdraw_points = [@balance - @min_withdraw, 0].max
  end

  def load_lifetime_stats
    wallet = current_user.wallet
    
    @lifetime_earnings = wallet&.total_earned || 0
    @referral_bonus = wallet&.total_referral_earned || 0
    
    # Average daily earnings
    days_active = current_user.task_completions.approved.select('DATE(reviewed_at)').distinct.count
    @avg_daily_earnings = days_active > 0 ? (@lifetime_earnings / days_active).round(2) : 0
    
    # Bonus earnings from streak and referral
    @bonus_earnings = @referral_bonus
    @daily_bonus = 0 # Placeholder for future implementation
    @promo_bonus = 0 # Placeholder for future implementation
    
    # Conversion rate
    @tasks_started = current_user.task_completions.count
    @tasks_completed = current_user.task_completions.approved.count
    @conversion_rate = @tasks_started > 0 ? ((@tasks_completed.to_f / @tasks_started) * 100).round(1) : 0
  end

  def load_transactions
    @transactions = current_user.wallet&.transactions&.recent&.limit(10)&.map do |tx|
      {
        id: tx.id,
        type: tx.transaction_type,
        description: tx.description || tx.transaction_type.titleize,
        amount: tx.amount,
        date: format_transaction_date(tx.created_at),
        status: tx.status,
        is_credit: tx.credit?
      }
    end || []
  end

  def masked_card_number(card_number)
    return '•••• •••• •••• ••••' unless card_number.present?
    "•••• •••• •••• #{card_number.last(4)}"
  end

  def format_transaction_date(date)
    if date.today?
      "Today, #{date.strftime('%I:%M %p')}"
    elsif date.yesterday?
      'Yesterday'
    elsif date > 7.days.ago
      "#{(Date.current - date.to_date).to_i} days ago"
    else
      date.strftime('%b %d, %Y')
    end
  end
end
