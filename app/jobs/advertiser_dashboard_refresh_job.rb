# Advertiser Dashboard Refresh Job
# Periodically refreshes dashboard data for all advertisers

class AdvertiserDashboardRefreshJob < ApplicationJob
  queue_as :default

  def perform
    puts "=== AdvertiserDashboardRefreshJob: Starting refresh ==="
    Rails.logger.info "=== AdvertiserDashboardRefreshJob: Starting refresh ==="
    
    advertisers = User.where(role: 'advertiser')
    count = advertisers.count
    
    puts "Found #{count} advertisers"
    Rails.logger.info "AdvertiserDashboardRefreshJob: Found #{count} advertisers"
    
    advertisers.find_each do |advertiser|
      puts "Broadcasting ALL sections to advertiser #{advertiser.id}"
      Rails.logger.info "AdvertiserDashboardRefreshJob: Broadcasting to advertiser #{advertiser.id}"
      
      # Broadcast to ALL pages - Dashboard, Budget, Reports, Audience
      AdvertiserDashboardBroadcastJob.perform_later(advertiser.id)
      BudgetPageBroadcastJob.perform_later(advertiser.id)
      ReportsPageBroadcastJob.perform_later(advertiser.id)
      AudiencePageBroadcastJob.perform_later(advertiser.id)
    end
    
    puts "=== Completed refresh for #{count} advertisers ==="
    Rails.logger.info "=== AdvertiserDashboardRefreshJob: Completed ==="
  end
end