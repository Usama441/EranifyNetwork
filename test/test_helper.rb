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
    
    # Helper to create an advertiser with wallet
    def create_advertiser_with_wallet(email: nil, balance: 1000)
      unique_email = email || "advertiser#{SecureRandom.hex(8)}@test.com"
      # Valid Pakistan phone format: 11 digits starting with 0
      unique_phone = "03#{rand(1000000000..9999999999)}"
      
      user = User.create!(
        email: unique_email,
        password: "password123",
        first_name: "Advertiser",
        last_name: "User",
        phone: unique_phone,
        role: "advertiser",
        verified_at: Time.current
      )
      
      # Use find_or_create_by to avoid duplicate wallet error
      wallet = Wallet.find_or_create_by!(user: user)
      wallet.update!(balance: balance)
      user
    end
    
    # Helper to create a platform with task actions
    def create_platform_with_actions(name: "instagram", actions: nil)
      # Find or create platform
      platform = Platform.find_or_create_by!(name: name) do |p|
        p.display_name = name.capitalize
        p.gradient = "#3b82f6"
        p.color = "#3b82f6"
        p.active = true
        p.sort_order = 1
      end
      
      default_actions = actions || [
        { action: "follow", display_name: "Follow Account", default_points: 5 },
        { action: "like", display_name: "Like Post", default_points: 3 }
      ]
      
      default_actions.each_with_index do |action_data, index|
        TaskAction.find_or_create_by!(platform: platform, action: action_data[:action]) do |ta|
          ta.display_name = action_data[:display_name]
          ta.default_points = action_data[:default_points]
          ta.action_type = "social"
          ta.active = true
          ta.sort_order = index + 1
        end
      end
      
      # Clear cached class methods in controller
      Advertiser::CampaignWizardController.instance_variable_set(:@platform_task_types, nil)
      Advertiser::CampaignWizardController.instance_variable_set(:@cost_rates, nil)
      
      platform
    end
    
    # Seed standard platforms for wizard tests
    def seed_wizard_platforms
      create_platform_with_actions(name: "instagram", actions: [
        { action: "follow", display_name: "Follow Account", default_points: 5 },
        { action: "like", display_name: "Like Post", default_points: 3 },
        { action: "comment", display_name: "Comment", default_points: 4 },
        { action: "save", display_name: "Save Post", default_points: 2 }
      ])
      
      create_platform_with_actions(name: "youtube", actions: [
        { action: "subscribe", display_name: "Subscribe", default_points: 5 },
        { action: "video_view", display_name: "Watch Video", default_points: 2 },
        { action: "like", display_name: "Like Video", default_points: 2 }
      ])
      
      create_platform_with_actions(name: "tiktok", actions: [
        { action: "follow", display_name: "Follow", default_points: 5 },
        { action: "like", display_name: "Like", default_points: 3 },
        { action: "video_view", display_name: "Watch", default_points: 2 }
      ])
    end
    
    # Helper to setup complete wizard session data
    def setup_wizard_session_data(platform: "instagram", task_types: ["follow"], title: "Test Campaign", total_users: 10, balance: 1000)
      create_platform_with_actions(platform)
      advertiser = create_advertiser_with_wallet(balance: balance)
      
      {
        advertiser: advertiser,
        platform: platform,
        task_types: task_types,
        title: title,
        total_users: total_users
      }
    end
  end
end
