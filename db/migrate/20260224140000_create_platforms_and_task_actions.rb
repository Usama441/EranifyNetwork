class CreatePlatformsAndTaskActions < ActiveRecord::Migration[8.0]
  def change
    # Create platforms table
    create_table :platforms do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :display_name, null: false
      t.text :icon_svg
      t.string :gradient
      t.string :color, default: '#3b82f6'
      t.boolean :active, default: true
      t.integer :sort_order, default: 0
      t.text :description
      
      t.timestamps
    end
    
    # Create task_actions table
    create_table :task_actions do |t|
      t.string :action, null: false
      t.string :display_name, null: false
      t.string :action_type
      t.integer :default_points, default: 5
      t.references :platform, null: false, foreign_key: true
      t.boolean :active, default: true
      t.integer :sort_order, default: 0
      t.text :description
      t.text :icon_svg
      
      t.timestamps
    end
    
    # Add index for unique action per platform
    add_index :task_actions, [:platform_id, :action], unique: true
    add_index :task_actions, :active
  end
end