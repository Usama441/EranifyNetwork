class AddPerformanceIndexes < ActiveRecord::Migration[8.0]
  def change
    # Add composite index for common advertiser task queries
    add_index :tasks, [:advertiser_id, :status], name: 'index_tasks_on_advertiser_id_and_status'
    
    # Add index for task completions date filtering
    add_index :task_completions, :completed_at, name: 'index_task_completions_on_completed_at'
    
    # Add index for wallet transactions date queries
    add_index :wallet_transactions, :created_at, name: 'index_wallet_transactions_on_created_at'
    
    # Add composite index for wallet transactions by wallet and type
    add_index :wallet_transactions, [:wallet_id, :transaction_type], name: 'index_wallet_transactions_on_wallet_and_type'
    
    # Add composite index for task completions by task and status
    add_index :task_completions, [:task_id, :status], name: 'index_task_completions_on_task_and_status'
  end
end