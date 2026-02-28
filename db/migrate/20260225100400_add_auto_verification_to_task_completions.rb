class AddAutoVerificationToTaskCompletions < ActiveRecord::Migration[8.0]
  def change
    # Verification method tracking
    add_column :task_completions, :verification_method, :string
    add_column :task_completions, :auto_verified_at, :datetime
    
    # Store verification data (flexible JSON for different types)
    add_column :task_completions, :verification_data, :jsonb, default: {}
    
    # Reference to specific verification record
    add_column :task_completions, :verification_token_id, :bigint
    add_column :task_completions, :video_session_id, :bigint
    add_column :task_completions, :install_event_id, :bigint
    
    add_index :task_completions, :verification_method
    add_index :task_completions, :auto_verified_at
  end
end