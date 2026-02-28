class CreateTaskCompletions < ActiveRecord::Migration[8.0]
  def change
    create_table :task_completions do |t|
      t.references :user, null: false, foreign_key: true
      t.references :task, null: false, foreign_key: true
      t.string :status, default: 'pending'
      t.string :proof_url
      t.text :submission_data
      t.integer :points_awarded
      t.decimal :amount_awarded, precision: 10, scale: 2
      t.datetime :completed_at
      t.datetime :reviewed_at
      t.references :reviewer, foreign_key: { to_table: :users }
      t.text :rejection_reason
      t.string :ip_address

      t.timestamps
    end

    add_index :task_completions, [:user_id, :task_id], unique: true
    add_index :task_completions, [:user_id, :status]
    add_index :task_completions, :status
  end
end
