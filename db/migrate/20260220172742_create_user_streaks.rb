class CreateUserStreaks < ActiveRecord::Migration[8.0]
  def change
    create_table :user_streaks do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.integer :current_streak, default: 0
      t.integer :longest_streak, default: 0
      t.date :last_activity_date
      t.jsonb :week_data, default: {}
      t.boolean :bonus_awarded_this_week, default: false
      t.integer :current_bonus_percentage, default: 0

      t.timestamps
    end
  end
end
