class CreateUserSessions < ActiveRecord::Migration[8.0]
  def change
    create_table :user_sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :session_id, null: false
      t.string :ip_address
      t.string :user_agent
      t.string :device_name
      t.datetime :last_active
      t.timestamps
    end
    
    add_index :user_sessions, :session_id, unique: true
  end
end