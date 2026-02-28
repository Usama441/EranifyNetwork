class CreateVideoWatchSessions < ActiveRecord::Migration[8.0]
  def change
    create_table :video_watch_sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.references :task, null: false, foreign_key: true
      
      # Video details
      t.string :video_id
      t.string :video_platform
      t.integer :video_duration
      
      # Watch tracking
      t.datetime :started_at
      t.datetime :completed_at
      t.integer :watch_duration
      t.decimal :watch_percentage, precision: 5, scale: 2
      
      # Session tracking
      t.string :session_token
      t.string :ip_address
      t.string :device_fingerprint
      
      # Status
      t.string :status, default: 'started'
      
      # Verification
      t.datetime :verified_at
      
      t.timestamps
    end
    
    add_index :video_watch_sessions, [:user_id, :task_id]
    add_index :video_watch_sessions, [:user_id, :task_id, :status]
    add_index :video_watch_sessions, :session_token
  end
end