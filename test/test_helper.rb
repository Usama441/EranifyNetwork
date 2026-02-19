ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Disable fixtures - we create users dynamically in tests
    # fixtures :all

    # Add more helper methods to be used by all tests here...
    
    # Helper to sign in a user in tests
    def sign_in(user)
      post user_session_path, params: {
        user: {
          email: user.email,
          password: "password123"
        }
      }
    end
    
    # Helper to create a verified user
    def create_verified_user(email: "verified@example.com", role: "earner")
      User.create!(
        email: email,
        password: "password123",
        first_name: "Test",
        last_name: "User",
        phone: "03001234567",
        role: role,
        verified_at: Time.current
      )
    end
    
    # Helper to create an unverified user
    def create_unverified_user(email: "unverified@example.com")
      User.create!(
        email: email,
        password: "password123",
        first_name: "Test",
        last_name: "User",
        phone: "03001234567",
        verification_code: "123456",
        code_sent_at: Time.current
      )
    end
  end
end
