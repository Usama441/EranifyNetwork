class CreateTaskVerificationTokens < ActiveRecord::Migration[8.0]
  def change
    create_table :task_verification_tokens do |t|
      t.references :user, null: false, foreign_key: true
      t.references :task, null: false, foreign_key: true
      
      # Unique secure token
      t.string :token, null: false, index: { unique: true }
      
      # Tracking timestamps
      t.datetime :clicked_at
      t.datetime :verified_at
      t.datetime :expires_at, null: false
      
      # Fraud prevention
      t.string :ip_address
      t.string :user_agent
      t.string :device_fingerprint
      t.string :referrer_source
      
      # Status
      t.string :status, default: 'pending'
      
      t.timestamps
    end
    
    add_index :task_verification_tokens, [:user_id, :task_id], unique: true
    add_index :task_verification_tokens, :expires_at
    add_index :task_verification_tokens, :status
  end
end