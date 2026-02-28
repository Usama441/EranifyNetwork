class CreateWithdrawals < ActiveRecord::Migration[8.0]
  def change
    create_table :withdrawals do |t|
      t.references :user, null: false, foreign_key: true
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :payment_method, null: false
      t.jsonb :payment_details, default: {}
      t.string :status, default: 'pending'
      t.datetime :processed_at
      t.references :processed_by, foreign_key: { to_table: :users }
      t.text :rejection_reason
      t.string :transaction_reference
      t.decimal :fee, precision: 10, scale: 2, default: 0.0

      t.timestamps
    end

    add_index :withdrawals, [:user_id, :status]
    add_index :withdrawals, :status
  end
end
