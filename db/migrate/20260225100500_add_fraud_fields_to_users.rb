class AddFraudFieldsToUsers < ActiveRecord::Migration[7.2]
  def change
    add_column :users, :fraud_flagged, :boolean, default: false
    add_column :users, :fraud_reason, :text
    add_column :users, :fraud_flagged_at, :datetime
    add_column :users, :risk_score, :integer, default: 0
    
    add_index :users, :fraud_flagged
    add_index :users, :risk_score
  end
end