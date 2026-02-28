class Wallet < ApplicationRecord
  # Include concerns
  include Pointable

  belongs_to :user

  # Associations
  has_many :transactions, class_name: 'WalletTransaction', dependent: :destroy

  # Validations
  validates :balance, numericality: { greater_than_or_equal_to: 0 }
  validates :pending_balance, numericality: { greater_than_or_equal_to: 0 }
  validates :locked_balance, numericality: { greater_than_or_equal_to: 0 }

  # Callbacks
  before_create :generate_card_details

  # Total balance (available + pending + locked)
  def total_balance
    balance + pending_balance + locked_balance
  end

  # Can withdraw?
  def can_withdraw?(amount)
    balance >= amount && amount >= SystemSetting.minimum_withdrawal_amount
  end

  # Credit balance
  def credit!(amount, transaction_type:, reference: nil, description: nil)
    transaction do
      self.balance += amount
      self.total_earned += amount
      self.total_points = (total_earned * SystemSetting.points_to_rupee_rate).to_i
      save!

      transactions.create!(
        amount: amount,
        transaction_type: transaction_type,
        reference: reference,
        description: description,
        balance_after: balance
      )
    end
  end

  # Debit balance
  def debit!(amount, transaction_type:, reference: nil, description: nil)
    transaction do
      raise InsufficientBalanceError, 'Insufficient balance' if balance < amount

      self.balance -= amount
      self.total_withdrawn += amount
      save!

      transactions.create!(
        amount: -amount,
        transaction_type: transaction_type,
        reference: reference,
        description: description,
        balance_after: balance
      )
    end
  end

  # Add to pending balance
  def add_pending!(amount)
    update!(pending_balance: pending_balance + amount)
  end

  # Move from pending to balance
  def confirm_pending!(amount)
    transaction do
      self.pending_balance -= amount
      self.balance += amount
      self.total_earned += amount
      self.total_points = (total_earned * SystemSetting.points_to_rupee_rate).to_i
      save!
    end
  end

  # Lock balance for withdrawal
  def lock_for_withdrawal!(amount)
    transaction do
      raise InsufficientBalanceError, 'Insufficient balance' if balance < amount
      self.balance -= amount
      self.locked_balance += amount
      save!
    end
  end

  # Unlock balance (failed withdrawal)
  def unlock!(amount)
    transaction do
      self.locked_balance -= amount
      self.balance += amount
      save!
    end
  end

  # Confirm locked balance (successful withdrawal)
  def confirm_withdrawal!(amount)
    transaction do
      self.locked_balance -= amount
      self.total_withdrawn += amount
      save!
    end
  end

  # Add referral earnings
  def add_referral_earnings!(amount)
    transaction do
      self.balance += amount
      self.total_earned += amount
      self.total_referral_earned += amount
      self.total_points = (total_earned * SystemSetting.points_to_rupee_rate).to_i
      save!

      transactions.create!(
        amount: amount,
        transaction_type: 'referral_bonus',
        description: 'Referral bonus earned',
        balance_after: balance
      )
    end
  end

  # Display balance
  def display_balance
    "Rs. #{balance.round(2)}"
  end

  private

  def generate_card_details
    self.card_number ||= generate_card_number
    self.card_expiry ||= 5.years.from_now.strftime('%m/%y')
    self.card_cvv ||= SecureRandom.random_number(100..999).to_s
  end

  def generate_card_number
    "4532#{SecureRandom.random_number(1000000000000).to_s.rjust(12, '0')}"
  end
end

# Custom error
class InsufficientBalanceError < StandardError; end
