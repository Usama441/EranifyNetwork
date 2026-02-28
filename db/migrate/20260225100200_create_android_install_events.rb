class CreateAndroidInstallEvents < ActiveRecord::Migration[8.0]
  def change
    create_table :android_install_events do |t|
      t.references :user, null: false, foreign_key: true
      t.references :task, null: false, foreign_key: true
      
      # Google Play Install Referrer Data
      t.string :install_referrer
      t.string :package_name
      
      # Timestamps from Google Play
      t.datetime :click_timestamp
      t.datetime :install_timestamp
      
      # Verification
      t.datetime :verified_at
      t.string :status, default: 'pending'
      
      # Raw referrer data (JSON)
      t.jsonb :referrer_data, default: {}
      
      # Additional tracking
      t.string :ip_address
      t.string :device_id
      
      t.timestamps
    end
    
    add_index :android_install_events, [:user_id, :task_id], unique: true
    add_index :android_install_events, :install_referrer
    add_index :android_install_events, :status
  end
end