class CreateTasks < ActiveRecord::Migration[8.0]
  def change
    create_table :tasks do |t|
      t.string :title, null: false
      t.text :description
      t.text :instructions
      t.string :task_type, null: false
      t.string :platform
      t.string :url
      t.integer :reward_points, null: false, default: 0
      t.string :status, default: 'active'
      t.integer :max_completions
      t.integer :current_completions, default: 0
      t.boolean :proof_required, default: false
      t.string :proof_type
      t.integer :estimated_time
      t.references :advertiser, foreign_key: { to_table: :users }, index: true
      t.string :color, default: '#3b82f6'
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :tasks, [:status, :task_type]
  end
end
