class CreateUserPreferences < ActiveRecord::Migration[8.0]
  def change
    create_table :user_preferences do |t|
      t.references :user, null: false, foreign_key: true
      
      # Notification Settings
      t.boolean :email_notifications, default: true
      t.boolean :push_notifications, default: false
      t.boolean :marketing_emails, default: true
      t.boolean :task_reminders, default: true
      t.boolean :withdrawal_notifications, default: true
      t.boolean :referral_notifications, default: true
      
      # App Preferences
      t.string :language, default: 'en'
      t.string :currency, default: 'PKR'
      t.string :theme, default: 'dark'
      
      # Privacy Settings
      t.boolean :profile_visible, default: true
      t.boolean :show_activity_status, default: true
      
      t.timestamps
    end
  end
end