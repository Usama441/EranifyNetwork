class AddPriorityToNotifications < ActiveRecord::Migration[8.0]
  def change
    add_column :notifications, :priority, :integer, default: 1, null: false
    add_index :notifications, :priority
  end
end