# Application Cable Connection
# Handles authentication for WebSocket connections via Action Cable

module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      self.current_user = find_verified_user
    end

    private

    def find_verified_user
      # For development with async adapter, get user from warden
      if env['warden']
        user = env['warden'].user(:user)
        return user if user
      end
      
      # Return nil for anonymous connections
      nil
    rescue => e
      Rails.logger.error "ActionCable connection error: #{e.message}"
      nil
    end
  end
end