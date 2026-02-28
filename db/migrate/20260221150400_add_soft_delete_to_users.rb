class AddSoftDeleteToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :deleted_at, :datetime
    add_column :users, :deactivated_at, :datetime
    
    add_index :users, :deleted_at
    add_index :users, :deactivated_at
  end
end