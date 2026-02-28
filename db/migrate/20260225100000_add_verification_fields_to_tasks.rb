class AddVerificationFieldsToTasks < ActiveRecord::Migration[8.0]
  def change
    # Add verification type enum
    add_column :tasks, :verification_type, :string, default: 'manual'
    
    # For Video Tasks (YouTube Shorts)
    add_column :tasks, :video_url, :string
    add_column :tasks, :video_duration, :integer
    add_column :tasks, :video_platform, :string
    add_column :tasks, :video_id, :string
    
    # For Android App Install Tasks
    add_column :tasks, :android_package_name, :string
    add_column :tasks, :play_store_url, :string
    
    # For Website Tasks
    add_column :tasks, :target_url, :string
    add_column :tasks, :token_expiry_hours, :integer, default: 24
    
    # Add indexes
    add_index :tasks, :verification_type
    add_index :tasks, :android_package_name
  end
end