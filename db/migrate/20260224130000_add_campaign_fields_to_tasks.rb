class AddCampaignFieldsToTasks < ActiveRecord::Migration[8.0]
  def change
    add_column :tasks, :start_date, :datetime
    add_column :tasks, :end_date, :datetime
    add_column :tasks, :daily_limit, :integer
    add_column :tasks, :total_budget, :decimal, precision: 12, scale: 2
    add_column :tasks, :budget_per_action, :decimal, precision: 12, scale: 2
    add_column :tasks, :manual_approval, :boolean, default: false
    add_column :tasks, :cover_image_url, :string
    add_column :tasks, :max_users, :integer
    
    # Add index for date queries
    add_index :tasks, :start_date
    add_index :tasks, :end_date
    add_index :tasks, :status
  end
end