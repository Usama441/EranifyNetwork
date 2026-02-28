# Audience Page Broadcast Job
# Broadcasts real-time updates to audience page cards

class AudiencePageBroadcastJob < ApplicationJob
  queue_as :default

  def perform(user_id)
    puts "=== AudiencePageBroadcastJob: Starting for user #{user_id} ==="
    @user = User.find_by(id: user_id)
    
    return unless @user&.advertiser? || @user&.admin?
    
    # Broadcast demographics
    broadcast_demographics
    
    # Broadcast age distribution
    broadcast_age_distribution
    
    # Broadcast device types
    broadcast_device_types
    
    # Broadcast locations
    broadcast_locations
    
    puts "=== AudiencePageBroadcastJob: Complete ==="
  end

  private

  def broadcast_demographics
    demographics = calculate_demographics
    html = render_partial('advertiser/analytics/demographics_card', demographics: demographics)
    broadcast('audience', 'demographics_card', html)
  end

  def broadcast_age_distribution
    age_data = calculate_age_distribution
    html = render_partial('advertiser/analytics/age_distribution', age_data: age_data)
    broadcast('audience', 'age_distribution', html)
  end

  def broadcast_device_types
    devices = calculate_device_types
    html = render_partial('advertiser/analytics/device_types', devices: devices)
    broadcast('audience', 'device_types', html)
  end

  def broadcast_locations
    locations = calculate_locations
    html = render_partial('advertiser/analytics/top_locations', locations: locations)
    broadcast('audience', 'top_locations', html)
  end

  def calculate_demographics
    { male: 60, female: 40 }
  end

  def calculate_age_distribution
    [
      { range: '18-24 years', percentage: 35, color: '#3b82f6' },
      { range: '25-34 years', percentage: 40, color: '#8b5cf6' },
      { range: '35-44 years', percentage: 15, color: '#34d399' },
      { range: '45+ years', percentage: 10, color: '#fbbf24' }
    ]
  end

  def calculate_device_types
    { mobile: 75, desktop: 20, tablet: 5 }
  end

  def calculate_locations
    [
      { code: 'PK', name: 'Pakistan', percentage: 70, users: '70K', color: '#34d399' },
      { code: 'IN', name: 'India', percentage: 15, users: '15K', color: '#fbbf24' },
      { code: 'AE', name: 'UAE', percentage: 8, users: '8K', color: '#3b82f6' },
      { code: 'OT', name: 'Others', percentage: 7, users: '7K', color: '#8b5cf6' }
    ]
  end

  def render_partial(partial, locals = {})
    ApplicationController.renderer.render(
      partial: partial,
      locals: locals,
      layout: false
    )
  rescue => e
    puts "Render error: #{e.message}"
    ""
  end

  def broadcast(stream_name, target_id, content)
    ActionCable.server.broadcast(
      "advertiser_dashboard:#{@user.id}:#{stream_name}",
      {
        action: 'update',
        target: target_id,
        content: content
      }
    )
  end
end