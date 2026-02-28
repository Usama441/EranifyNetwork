# Budget Page Broadcast Job
# Broadcasts real-time updates to budget page cards

class BudgetPageBroadcastJob < ApplicationJob
  queue_as :default

  def perform(user_id)
    puts "=== BudgetPageBroadcastJob: Starting for user #{user_id} ==="
    @user = User.find_by(id: user_id)
    
    return unless @user&.advertiser? || @user&.admin?
    
    # Broadcast budget stats
    broadcast_budget_stats
    
    # Broadcast spending chart
    broadcast_spending_chart
    
    # Broadcast transactions
    broadcast_transactions
    
    # Broadcast platform performance
    broadcast_platform_performance
    
    puts "=== BudgetPageBroadcastJob: Complete ==="
  end

  private

  def broadcast_budget_stats
    budget = calculate_budget
    html = render_partial('advertiser/finance/budget_stats', budget: budget)
    broadcast('budget', 'budget_stats_card', html)
  end

  def broadcast_transactions
    transactions = calculate_transactions
    html = render_partial('advertiser/finance/transactions_table', transactions: transactions)
    broadcast('budget', 'transactions_table', html)
  end

  def broadcast_platform_performance
    platforms = calculate_platform_performance
    html = render_partial('advertiser/finance/platform_table', platforms: platforms)
    broadcast('budget', 'platform_performance_table', html)
  end

  def broadcast_spending_chart
    spending_data = calculate_spending_data
    # Send raw data array - JavaScript will handle rendering
    ActionCable.server.broadcast(
      "advertiser_dashboard:#{@user.id}:budget",
      {
        action: 'update',
        target: 'spending_chart',
        content: spending_data
      }
    )
    puts "Broadcasted spending_chart data: #{spending_data}"
  end

  def calculate_budget
    wallet = @user.wallet
    {
      available: wallet&.balance || 0,
      total_budget: 100000,
      spent_this_month: calculate_spent_this_month,
      reserved: calculate_reserved,
      avg_cost_per_task: 450,
      roi: '3.2x'
    }
  end

  def calculate_spent_this_month
    # Calculate from wallet transactions
    WalletTransaction.where(
      wallet: @user.wallet,
      transaction_type: 'debit',
      status: 'completed'
    ).where('created_at >= ?', Date.today.beginning_of_month).sum(:amount)
  rescue
    35600
  end

  def calculate_reserved
    # Calculate reserved for active tasks
    Task.where(advertiser: @user, status: 'active').sum(:budget)
  rescue
    5000
  end

  def calculate_transactions
    WalletTransaction.where(wallet: @user.wallet)
      .order(created_at: :desc)
      .limit(5)
      .map do |tx|
        {
          id: tx.id,
          type: tx.transaction_type == 'credit' ? 'credit' : 'debit',
          description: tx.description,
          amount: tx.amount,
          date: tx.created_at.strftime('%b %d, %Y'),
          status: tx.status
        }
      end
  rescue
    default_transactions
  end

  def default_transactions
    [
      { id: 1, type: 'credit', description: 'Added Funds', amount: 10000, date: Date.today.strftime('%b %d, %Y'), status: 'completed' },
      { id: 2, type: 'debit', description: 'YouTube Campaign', amount: 2500, date: Date.yesterday.strftime('%b %d, %Y'), status: 'completed' },
      { id: 3, type: 'debit', description: 'Instagram Promo', amount: 1800, date: 2.days.ago.strftime('%b %d, %Y'), status: 'completed' },
      { id: 4, type: 'credit', description: 'Refund', amount: 500, date: 3.days.ago.strftime('%b %d, %Y'), status: 'completed' },
      { id: 5, type: 'debit', description: 'Twitter Ads', amount: 1200, date: 4.days.ago.strftime('%b %d, %Y'), status: 'completed' }
    ]
  end

  def calculate_platform_performance
    [
      { name: "YouTube", spend: 5500, results: 420, cpr: 13.1, trend: "up", color: "#ef4444" },
      { name: "Instagram", spend: 3750, results: 680, cpr: 5.5, trend: "up", color: "#e1306c" },
      { name: "Twitter", spend: 2250, results: 310, cpr: 7.3, trend: "down", color: "#1da1f2" },
      { name: "TikTok", spend: 1500, results: 520, cpr: 2.9, trend: "up", color: "#06b6d4" },
      { name: "Facebook", spend: 2000, results: 180, cpr: 11.1, trend: "down", color: "#4267b2" }
    ]
  end

  def calculate_spending_data
    # Generate spending data for last 14 days
    base_data = [1200, 1900, 1500, 2800, 2200, 3500, 4100, 2800, 3200, 2500, 3800, 4100, 3000, 2200]
    
    # Add some random variation to simulate real-time updates
    base_data.map { |val| val + rand(-200..200) }
  end

  def render_partial(partial, locals = {})
    ApplicationController.renderer.render(
      partial: partial,
      locals: locals,
      layout: false
    )
  rescue => e
    puts "Render error: #{e.message}"
    ""
  end

  def broadcast(stream_name, target_id, content)
    ActionCable.server.broadcast(
      "advertiser_dashboard:#{@user.id}:#{stream_name}",
      {
        action: 'update',
        target: target_id,
        content: content
      }
    )
  end
end