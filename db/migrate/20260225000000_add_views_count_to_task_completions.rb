class AddViewsCountToTaskCompletions < ActiveRecord::Migration[8.0]
  def change
    add_column :task_completions, :views_count, :integer, default: 1, null: false
    
    # Add index for querying views
    add_index :task_completions, :views_count
  end
end