class UserSession < ApplicationRecord
  belongs_to :user
  
  validates :session_id, presence: true, uniqueness: true
  validates :ip_address, presence: true
  
  scope :active, -> { where('last_active > ?', 30.days.ago) }
  scope :recent, -> { order(last_active: :desc) }
  
  def self.create_from_request(user, request)
    create!(
      user: user,
      session_id: SecureRandom.uuid,
      ip_address: request.remote_ip,
      user_agent: request.user_agent,
      device_name: parse_device_name(request.user_agent),
      last_active: Time.current
    )
  end
  
  def self.parse_device_name(user_agent)
    return 'Unknown Device' unless user_agent
    
    if user_agent.include?('Mac')
      'Mac'
    elsif user_agent.include?('Windows')
      'Windows PC'
    elsif user_agent.include?('iPhone')
      'iPhone'
    elsif user_agent.include?('Android')
      'Android'
    else
      'Unknown Device'
    end
  end
  
  def current?(current_session_id)
    session_id == current_session_id
  end
end