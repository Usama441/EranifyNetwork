class Withdrawal < ApplicationRecord
  belongs_to :user
  belongs_to :processed_by, class_name: 'User', optional: true

  # Enums
  enum :status, { pending: 'pending', processing: 'processing', completed: 'completed', rejected: 'rejected' }
  enum :payment_method, { easypaisa: 'easypaisa', jazzcash: 'jazzcash', bank: 'bank', usdt: 'usdt' }

  # Validations
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validate :minimum_amount
  validate :sufficient_balance, on: :create
  validate :kyc_must_be_approved, on: :create

  # Scopes
  scope :recent, -> { order(created_at: :desc) }
  scope :pending, -> { where(status: 'pending') }
  scope :completed, -> { where(status: 'completed') }
  scope :successful, -> { where(status: ['completed', 'processing']) }

  # Process withdrawal
  def process!(processor)
    return unless pending?
    
    update!(status: 'processing', processed_by: processor, processed_at: Time.current)
    user.wallet.lock_for_withdrawal!(amount)
  end

  # Complete withdrawal
  def complete!(reference: nil)
    return unless processing?
    
    transaction do
      user.wallet.confirm_withdrawal!(amount)
      user.wallet.transactions.create!(
        amount: -amount,
        transaction_type: 'withdrawal',
        description: "Withdrawal to #{payment_method}",
        balance_after: user.wallet.balance
      )
      update!(status: 'completed', transaction_reference: reference)
    end
  end

  # Reject withdrawal
  def reject!(reason: nil)
    return unless pending? || processing?
    
    transaction do
      user.wallet.unlock!(amount) if processing?
      update!(status: 'rejected', rejection_reason: reason)
    end
  end

  # Status badge
  def status_badge
    case status
    when 'pending' then { class: 'badge-warning', text: 'Pending' }
    when 'processing' then { class: 'badge-info', text: 'Processing' }
    when 'completed' then { class: 'badge-success', text: 'Completed' }
    when 'rejected' then { class: 'badge-danger', text: 'Rejected' }
    end
  end

  # Payment details display
  def payment_details_display
    case payment_method
    when 'easypaisa', 'jazzcash'
      "Account: #{payment_details['account_number']}"
    when 'bank'
      "#{payment_details['bank_name']} - #{payment_details['account_number']}"
    when 'usdt'
      payment_details['wallet_address']
    end
  end

  private

  def minimum_amount
    min = SystemSetting.minimum_withdrawal_amount
    errors.add(:amount, "must be at least Rs. #{min}") if amount && amount < min
  end

  def sufficient_balance
    errors.add(:amount, 'exceeds available balance') if amount && user&.balance && amount > user.balance
  end

  def kyc_must_be_approved
    unless user&.kyc_approved?
      errors.add(:base, 'KYC verification is required before making a withdrawal. Please complete your KYC verification.')
    end
  end
end
