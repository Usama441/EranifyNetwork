class AddInstagramVerificationToTasks < ActiveRecord::Migration[8.0]
  def change
    # Add target_instagram_username for verification matching
    add_column :tasks, :target_instagram_username, :string
    add_column :tasks, :verification_confidence_threshold, :float, default: 0.75
    
    # Add index for searching by target username
    add_index :tasks, :target_instagram_username
  end
end