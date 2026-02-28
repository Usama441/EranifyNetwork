class CreateWalletTransactions < ActiveRecord::Migration[8.0]
  def change
    create_table :wallet_transactions do |t|
      t.references :wallet, null: false, foreign_key: true
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :transaction_type, null: false
      t.string :reference_type
      t.bigint :reference_id
      t.text :description
      t.decimal :balance_after, precision: 12, scale: 2
      t.string :status, default: 'completed'
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :wallet_transactions, [:reference_type, :reference_id]
    add_index :wallet_transactions, [:wallet_id, :created_at]
  end
end
