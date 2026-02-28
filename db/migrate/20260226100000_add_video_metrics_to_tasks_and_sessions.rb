class AddVideoMetricsToTasksAndSessions < ActiveRecord::Migration[8.0]
  def change
    # Add cached video metrics to tasks
    add_column :tasks, :required_watch_seconds, :integer, default: 0 unless column_exists?(:tasks, :required_watch_seconds)
    add_column :tasks, :min_watch_percentage, :integer, default: 80 unless column_exists?(:tasks, :min_watch_percentage)
    
    # Add seek tracking to video_watch_sessions
    add_column :video_watch_sessions, :seek_count, :integer, default: 0 unless column_exists?(:video_watch_sessions, :seek_count)
    add_column :video_watch_sessions, :seek_flagged_at, :datetime unless column_exists?(:video_watch_sessions, :seek_flagged_at)
    add_column :video_watch_sessions, :resumed_at, :datetime unless column_exists?(:video_watch_sessions, :resumed_at)
    
    # Add checkpoint fields for long videos (resume capability)
    add_column :video_watch_sessions, :checkpoint_data, :jsonb, default: {} unless column_exists?(:video_watch_sessions, :checkpoint_data)
    add_column :video_watch_sessions, :last_checkpoint_at, :datetime unless column_exists?(:video_watch_sessions, :last_checkpoint_at)
    add_column :video_watch_sessions, :checkpoint_count, :integer, default: 0 unless column_exists?(:video_watch_sessions, :checkpoint_count)
    
    # Add abandoned_at for better session tracking
    add_column :video_watch_sessions, :abandoned_at, :datetime unless column_exists?(:video_watch_sessions, :abandoned_at)
    
    # Indexes for faster session queries (only add if not exists)
    unless index_exists?(:video_watch_sessions, [:user_id, :task_id, :status])
      add_index :video_watch_sessions, [:user_id, :task_id, :status]
    end
    
    unless index_exists?(:video_watch_sessions, :seek_count)
      add_index :video_watch_sessions, :seek_count
    end
  end
end