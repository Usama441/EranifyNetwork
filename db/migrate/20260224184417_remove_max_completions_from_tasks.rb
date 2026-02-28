class RemoveMaxCompletionsFromTasks < ActiveRecord::Migration[8.0]
  def change
    remove_column :tasks, :max_completions, :integer
  end
end
