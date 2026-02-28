class SocialAccount < ApplicationRecord
  # Associations
  belongs_to :user

  # Validations
  validates :provider, presence: true
  validates :uid, presence: true
  validates :uid, uniqueness: { scope: :provider }

  # Provider types
  PROVIDERS = {
    'google_oauth2' => 'Google'
  }.freeze

  # Scopes
  scope :google, -> { where(provider: 'google_oauth2') }

  # Check if Google account
  def google?
    provider == 'google_oauth2'
  end

  # Display name for provider
  def provider_name
    PROVIDERS[provider] || provider.titleize
  end

  # Create from OmniAuth hash
  def self.from_omniauth(auth, user)
    find_or_create_by(provider: auth.provider, uid: auth.uid) do |account|
      account.user = user
      account.email = auth.info.email
      account.name = auth.info.name
      account.raw_data = auth.to_h
    end
  end
end