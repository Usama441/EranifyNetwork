class WalletTransaction < ApplicationRecord
  belongs_to :wallet
  belongs_to :reference, polymorphic: true, optional: true

  # Callbacks
  after_create :broadcast_budget_update

  # Enums
  enum :transaction_type, { 
    earning: 'earning', 
    withdrawal: 'withdrawal', 
    referral_bonus: 'referral_bonus',
    streak_bonus: 'streak_bonus',
    bonus: 'bonus',
    adjustment: 'adjustment'
  }
  enum :status, { pending: 'pending', completed: 'completed', failed: 'failed' }

  # Scopes
  scope :recent, -> { order(created_at: :desc) }
  scope :earnings, -> { where(transaction_type: 'earning') }
  scope :withdrawals, -> { where(transaction_type: 'withdrawal') }
  scope :referral_bonuses, -> { where(transaction_type: 'referral_bonus') }

  # Delegations
  delegate :user, to: :wallet

  # Display amount
  def display_amount
    amount.negative? ? "- Rs. #{amount.abs.round(2)}" : "+ Rs. #{amount.round(2)}"
  end

  # Is credit?
  def credit?
    amount.positive?
  end

  # Is debit?
  def debit?
    amount.negative?
  end

  private

  def broadcast_budget_update
    # Notify the user if they are an advertiser
    return unless user&.advertiser?

    # Clear dashboard cache
    Advertiser::DashboardDataService.clear_cache(user.id)

    # Broadcast budget update to the advertiser's dashboard
    AdvertiserDashboardBroadcastJob.perform_later(user.id, :budget)
  end
end
