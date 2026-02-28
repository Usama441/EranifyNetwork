# frozen_string_literal: true

module Advertiser
  # Service to fetch and aggregate finance data for an advertiser
  class FinanceDataService
    CACHE_TTL = 5.minutes

    # Data structures
    BudgetData = Struct.new(:total_budget, :available, :spent_this_month, :pending, :reserved, keyword_init: true) do
      def budget_health_status
        return 'No Budget' if total_budget.zero?
        return 'Healthy' if available > total_budget * 0.2
        return 'Low Balance' if available > total_budget * 0.1
        'Critical'
      end
    end
    FinanceData = Struct.new(:budget, :transactions, :spending_chart, keyword_init: true) do
      delegate :budget_health_status, to: :budget, allow_nil: true
      
      def budget_allocation
        return nil if budget.nil?
        {
          active_campaigns: budget.reserved || 0,
          paused_campaigns: 0,
          available: budget.available || 0,
          pending: budget.pending || 0
        }
      end
    end
    DepositData = Struct.new(:packages, :payment_methods, :wallet, keyword_init: true)
    Invoice = Struct.new(:id, :invoice_number, :date, :campaign_name, :amount, :status, keyword_init: true)

    def initialize(user)
      @user = user
    end

    # Main data for budget page
    def budget_page_data
      Rails.cache.fetch(cache_key('budget_page'), expires_in: CACHE_TTL) do
        FinanceData.new(
          budget: build_budget_data,
          transactions: build_transactions,
          spending_chart: build_spending_chart
        )
      end
    end

    # Data for deposit page
    def deposit_page_data
      DepositData.new(
        packages: deposit_packages,
        payment_methods: payment_methods,
        wallet: @user.wallet
      )
    end

    # Data for invoices page
    def invoices_data
      Rails.cache.fetch(cache_key('invoices'), expires_in: CACHE_TTL) do
        build_invoices
      end
    end

    # Clear cache
    def self.clear_cache(user_id)
      Rails.cache.delete("advertiser_finance:#{user_id}:budget_page")
      Rails.cache.delete("advertiser_finance:#{user_id}:invoices")
    end

    private

    attr_reader :user

    # ============================================
    # BUDGET DATA
    # ============================================

    def build_budget_data
      wallet = user.wallet
      return BudgetData.new(total_budget: 0, available: 0, spent_this_month: 0, pending: 0, reserved: 0) if wallet.nil?

      BudgetData.new(
        total_budget: calculate_total_budget,
        available: wallet.balance,
        spent_this_month: calculate_monthly_spend(wallet),
        pending: pending_transactions_total(wallet),
        reserved: calculate_reserved_budget
      )
    end

    def calculate_total_budget
      Task.where(advertiser: user).sum(:total_budget)
    end

    def calculate_monthly_spend(wallet)
      wallet.transactions
            .where(transaction_type: 'debit', created_at: Time.current.beginning_of_month..Time.current)
            .sum(:amount)
    end

    def pending_transactions_total(wallet)
      wallet.transactions.where(status: 'pending').sum(:amount)
    end

    def calculate_reserved_budget
      result = Task.where(advertiser: user, status: 'active')
                   .left_joins(:task_completions)
                   .select('tasks.total_budget - COALESCE(SUM(task_completions.points_awarded), 0) as reserved')
                   .group('tasks.id')

      result.sum(&:reserved)
    rescue StandardError
      0
    end

    # ============================================
    # TRANSACTIONS
    # ============================================

    def build_transactions
      wallet = user.wallet
      return [] if wallet.nil?

      wallet.transactions.order(created_at: :desc).limit(10).map do |t|
        {
          id: t.id,
          date: t.created_at.strftime('%b %d'),
          description: t.description,
          amount: t.amount,
          type: t.transaction_type,
          status: t.status,
          balance_after: t.balance_after
        }
      end
    end

    # ============================================
    # SPENDING CHART
    # ============================================

    def build_spending_chart
      wallet = user.wallet
      return [] if wallet.nil?

      7.days.ago.to_date.upto(Date.current).map do |date|
        {
          date: date.strftime('%b %d'),
          amount: wallet.transactions
                       .where(transaction_type: 'debit', created_at: date.beginning_of_day..date.end_of_day)
                       .sum(:amount)
        }
      end
    end

    # ============================================
    # DEPOSIT DATA
    # ============================================

    def deposit_packages
      [
        { points: 500, price: 500, bonus: 0, popular: false },
        { points: 1000, price: 1000, bonus: 50, popular: false },
        { points: 2500, price: 2500, bonus: 200, popular: true },
        { points: 5000, price: 5000, bonus: 500, popular: false },
        { points: 10_000, price: 10_000, bonus: 1500, popular: false },
        { points: 25_000, price: 25_000, bonus: 5000, popular: false },
        { points: 50_000, price: 50_000, bonus: 12_500, popular: false }
      ]
    end

    def payment_methods
      [
        { name: 'JazzCash', icon: 'jazzcash', active: true },
        { name: 'EasyPaisa', icon: 'easypaisa', active: true },
        { name: 'Bank Transfer', icon: 'bank', active: true }
      ]
    end

    # ============================================
    # INVOICES
    # ============================================

    def build_invoices
      wallet = user.wallet
      return [] if wallet.nil?

      wallet.transactions
            .where(transaction_type: 'debit')
            .where.not(reference_type: nil)
            .order(created_at: :desc)
            .limit(20)
            .map { |t| invoice_hash(t) }
    end

    def invoice_hash(transaction)
      {
        id: transaction.id,
        invoice_number: "INV-#{transaction.id.to_s.rjust(6, '0')}",
        date: transaction.created_at,
        campaign_name: transaction.description,
        amount: transaction.amount,
        status: transaction.status
      }
    end

    # ============================================
    # HELPERS
    # ============================================

    def cache_key(suffix)
      "advertiser_finance:#{user.id}:#{suffix}"
    end
  end

  # Service for processing deposits
  class DepositService
    MIN_DEPOSIT = 100

    def initialize(user)
      @user = user
    end

    def process(amount, payment_method)
      return { success: false, error: "Minimum deposit is #{MIN_DEPOSIT} points." } if amount < MIN_DEPOSIT

      wallet = @user.wallet || @user.create_wallet!(balance: 0)

      ActiveRecord::Base.transaction do
        wallet.lock!
        wallet.update!(balance: wallet.balance + amount)

        WalletTransaction.create!(
          wallet: wallet,
          amount: amount,
          transaction_type: 'credit',
          description: "Deposit via #{payment_method}",
          balance_after: wallet.balance,
          status: 'completed',
          metadata: { payment_method: payment_method }
        )
      end

      # Clear finance cache
      FinanceDataService.clear_cache(@user.id)
      # Also clear dashboard cache
      DashboardDataService.clear_cache(@user.id)

      { success: true, amount: amount }
    rescue StandardError => e
      { success: false, error: e.message }
    end
  end
end