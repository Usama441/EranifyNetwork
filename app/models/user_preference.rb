class UserPreference < ApplicationRecord
  # Associations
  belongs_to :user

  # Validations
  validates :user_id, uniqueness: true

  # Language options
  LANGUAGES = {
    'en' => 'English',
    'ur' => 'اردو (Urdu)'
  }.freeze

  # Currency options
  CURRENCIES = {
    'PKR' => 'Pakistani Rupee',
    'USD' => 'US Dollar'
  }.freeze

  # Theme options
  THEMES = {
    'dark' => 'Dark',
    'light' => 'Light'
  }.freeze

  # Default values are set in migration

  # Get or create preferences for user
  def self.for_user(user)
    find_or_create_by!(user: user)
  end

  # Check if notifications are enabled
  def any_notifications_enabled?
    email_notifications || push_notifications || marketing_emails
  end
end