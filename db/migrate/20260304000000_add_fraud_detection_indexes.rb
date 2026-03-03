class AddFraudDetectionIndexes < ActiveRecord::Migration[8.0]
  def change
    # Composite index for IP + created_at queries (fraud detection)
    # Enables efficient queries like:
    # TaskCompletion.where(ip_address: ?).where(created_at: ?..?)
    add_index :task_completions, [:ip_address, :created_at]
  end
end