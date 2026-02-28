class AddTwoFactorToUserPreferences < ActiveRecord::Migration[8.0]
  def change
    add_column :user_preferences, :two_factor_enabled, :boolean, default: false
  end
end