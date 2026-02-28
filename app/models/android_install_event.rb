class AndroidInstallEvent < ApplicationRecord
  # Associations
  belongs_to :user
  belongs_to :task

  # Enums
  enum :status, { pending: 'pending', verified: 'verified', rejected: 'rejected' }

  # Validations
  validates :package_name, presence: true

  # Scopes
  scope :pending_verification, -> { pending }
  scope :verified_installs, -> { verified }

  # Verify the install
  def verify!
    return false if verified?

    update!(
      status: 'verified',
      verified_at: Time.current
    )
  end

  # Reject the install
  def reject!(reason: nil)
    return false if verified?

    update!(
      status: 'rejected',
      referrer_data: referrer_data.merge(rejection_reason: reason)
    )
  end

  # Check if install is from our campaign
  def from_our_campaign?
    return false unless install_referrer.present?

    # Check if referrer contains our tracking identifier
    install_referrer.include?('utm_source=earnyfy') ||
    install_referrer.include?('ref=earnyfy') ||
    install_referrer.include?('earnyfy_')
  end

  # Parse referrer data into hash
  def parsed_referrer_data
    return {} unless install_referrer.present?

    # Parse UTM parameters
    install_referrer.split('&').each_with_object({}) do |pair, hash|
      key, value = pair.split('=')
      hash[key] = CGI.unescape(value) if key && value
    end
  end

  # Time between click and install (in seconds)
  def install_delay
    return nil unless click_timestamp && install_timestamp

    (install_timestamp - click_timestamp).to_i
  end

  # Formatted install delay
  def install_delay_formatted
    return 'N/A' unless install_delay

    if install_delay < 60
      "#{install_delay} seconds"
    elsif install_delay < 3600
      "#{install_delay / 60} minutes"
    else
      "#{install_delay / 3600} hours"
    end
  end

  # Extract campaign from referrer
  def campaign_name
    parsed_referrer_data['utm_campaign'] || parsed_referrer_data['campaign']
  end

  # Extract source from referrer
  def source_name
    parsed_referrer_data['utm_source'] || parsed_referrer_data['source']
  end
end