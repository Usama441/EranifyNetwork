class AddReferralToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :referral_code, :string
    add_column :users, :referred_by_id, :integer
    
    add_index :users, :referral_code, unique: true
    add_index :users, :referred_by_id
  end
end
