class CreateReferrals < ActiveRecord::Migration[8.0]
  def change
    create_table :referrals do |t|
      t.references :referrer, null: false, foreign_key: { to_table: :users }, index: true
      t.references :referee, null: false, foreign_key: { to_table: :users }, index: { unique: true }
      t.string :status, default: 'pending'
      t.integer :bonus_awarded, default: 0
      t.decimal :percentage_earned, precision: 12, scale: 2, default: 0.0
      t.datetime :activated_at

      t.timestamps
    end
  end
end
