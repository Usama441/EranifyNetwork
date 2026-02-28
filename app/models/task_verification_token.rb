class TaskVerificationToken < ApplicationRecord
  # Associations
  belongs_to :user
  belongs_to :task

  # Enums
  enum :status, { pending: 'pending', clicked: 'clicked', verified: 'verified', expired: 'expired' }

  # Validations
  validates :token, presence: true, uniqueness: true
  validates :expires_at, presence: true

  # Callbacks
  before_validation :generate_token, on: :create

  # Scopes
  scope :valid, -> { where(status: ['pending', 'clicked']).where('expires_at > ?', Time.current) }
  scope :expired, -> { where('expires_at < ?', Time.current) }

  # Check if token is valid for verification
  def valid_for_verification?
    return false if expired?
    return false if verified?
    true
  end

  # Check if expired
  def expired?
    expires_at < Time.current
  end

  # Mark as clicked
  def mark_clicked!(ip_address:, user_agent: nil, device_fingerprint: nil)
    update!(
      clicked_at: Time.current,
      ip_address: ip_address,
      user_agent: user_agent,
      device_fingerprint: device_fingerprint,
      status: 'clicked'
    )
  end

  # Mark as verified
  def mark_verified!
    update!(
      verified_at: Time.current,
      status: 'verified'
    )
  end

  # Expire the token
  def expire!
    update!(status: 'expired')
  end

  # Generate tracking URL
  def tracking_url
    "#{Rails.application.config.base_url || 'https://earnyfy.com'}/r/#{token}"
  end

  private

  def generate_token
    self.token ||= SecureRandom.urlsafe_base64(32)
  end
end