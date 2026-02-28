class CreateWallets < ActiveRecord::Migration[8.0]
  def change
    create_table :wallets do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.decimal :balance, precision: 12, scale: 2, default: 0.0
      t.decimal :pending_balance, precision: 12, scale: 2, default: 0.0
      t.decimal :locked_balance, precision: 12, scale: 2, default: 0.0
      t.decimal :total_earned, precision: 12, scale: 2, default: 0.0
      t.decimal :total_withdrawn, precision: 12, scale: 2, default: 0.0
      t.decimal :total_referral_earned, precision: 12, scale: 2, default: 0.0
      t.integer :total_points, default: 0
      t.string :card_number
      t.string :card_expiry
      t.string :card_cvv

      t.timestamps
    end
  end
end
