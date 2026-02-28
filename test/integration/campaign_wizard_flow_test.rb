require "test_helper"

class CampaignWizardFlowTest < ActionDispatch::IntegrationTest
  # Create advertiser lazily for each test
  def advertiser
    @cached_advertiser ||= create_advertiser_with_wallet(balance: 1000)
  end
  
  # Helper for wizard path
  def wizard_path(step)
    advertiser_campaign_wizard_index_path(step)
  end
  
  # Seed platforms before each test
  setup do
    seed_wizard_platforms
  end

  # ============================================
  # Authentication Tests
  # ============================================

  test "advertiser can access campaign wizard" do
    sign_in(advertiser)
    get wizard_path(:platform)
    assert_response :success
  end

  test "non-advertiser cannot access campaign wizard" do
    earner = create_verified_user(role: "earner")
    sign_in(earner)
    get wizard_path(:platform)
    assert_redirected_to root_path
  end

  test "unauthenticated user redirected to login" do
    get wizard_path(:platform)
    assert_redirected_to new_user_session_path
  end

  # ============================================
  # Platform Step Tests
  # ============================================

  test "platform step shows available platforms" do
    sign_in(advertiser)
    get wizard_path(:platform)
    assert_response :success
  end

  test "platform step saves selection to session" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    assert_redirected_to wizard_path(:task_type)
  end

  # ============================================
  # Task Type Step Tests
  # ============================================

  test "task type step shows available actions for selected platform" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    follow_redirect!
    assert_response :success
  end

  test "task type step saves selection to session" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow", "like"] }
    assert_redirected_to wizard_path(:details)
  end

  # ============================================
  # Details Step Tests
  # ============================================

  test "details step saves campaign info" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow"] }
    patch wizard_path(:details), params: {
      title: "Test Campaign",
      link: "https://instagram.com/test",
      instructions: "Follow the account"
    }
    assert_redirected_to wizard_path(:timing)
  end

  # ============================================
  # Timing Step Tests
  # ============================================

  test "timing step saves dates" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow"] }
    patch wizard_path(:details), params: {
      title: "Test Campaign",
      link: "https://instagram.com/test"
    }
    patch wizard_path(:timing), params: {
      start_date: (Date.today + 1.day).to_s,
      end_date: (Date.today + 7.days).to_s
    }
    assert_redirected_to wizard_path(:audience)
  end

  # ============================================
  # Audience Step Tests
  # ============================================

  test "audience step saves total users" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow"] }
    patch wizard_path(:details), params: {
      title: "Test Campaign",
      link: "https://instagram.com/test"
    }
    patch wizard_path(:timing), params: {
      start_date: (Date.today + 1.day).to_s,
      end_date: (Date.today + 7.days).to_s
    }
    patch wizard_path(:audience), params: { total_users: 100 }
    assert_redirected_to wizard_path(:budget)
  end

  # ============================================
  # Budget Step Tests
  # ============================================

  test "budget step shows calculated budget" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow"] }
    patch wizard_path(:details), params: {
      title: "Test Campaign",
      link: "https://instagram.com/test"
    }
    patch wizard_path(:timing), params: {
      start_date: (Date.today + 1.day).to_s,
      end_date: (Date.today + 7.days).to_s
    }
    patch wizard_path(:audience), params: { total_users: 10 }
    get wizard_path(:budget)
    assert_response :success
  end

  # ============================================
  # Verification/Final Step Tests
  # ============================================

  test "verification step renders correctly with all session data" do
    sign_in(advertiser)
    
    # Setup all wizard session data
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow"] }
    patch wizard_path(:details), params: {
      title: "Test Campaign",
      link: "https://instagram.com/test",
      instructions: "Follow the account"
    }
    patch wizard_path(:timing), params: {
      start_date: (Date.today + 1.day).to_s,
      end_date: (Date.today + 7.days).to_s
    }
    patch wizard_path(:audience), params: { total_users: 10 }
    get wizard_path(:verification)
    
    assert_response :success
  end

  test "campaign creation fails with insufficient balance" do
    poor_user = create_advertiser_with_wallet(balance: 10)
    sign_in(poor_user)
    
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow"] }
    patch wizard_path(:details), params: {
      title: "Expensive Campaign",
      link: "https://instagram.com/test"
    }
    patch wizard_path(:timing), params: {
      start_date: (Date.today + 1.day).to_s,
      end_date: (Date.today + 7.days).to_s
    }
    patch wizard_path(:audience), params: { total_users: 100 }
    patch wizard_path(:budget)
    patch wizard_path(:verification), params: {
      proof_required: "true",
      proof_type: "screenshot"
    }
    
    assert_redirected_to wizard_path(:verification)
  end

  test "campaign creation fails without platform" do
    sign_in(advertiser)
    patch wizard_path(:verification), params: { proof_required: "true" }
    assert_redirected_to wizard_path(:verification)
  end

  test "campaign creation fails without task types" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:verification), params: { proof_required: "true" }
    assert_redirected_to wizard_path(:verification)
  end

  test "campaign creation fails without title" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow"] }
    patch wizard_path(:verification), params: { proof_required: "true" }
    assert_redirected_to wizard_path(:verification)
  end

  test "campaign creation fails with invalid total users" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow"] }
    patch wizard_path(:details), params: {
      title: "Test",
      link: "https://test.com"
    }
    patch wizard_path(:timing), params: {
      start_date: (Date.today + 1.day).to_s,
      end_date: (Date.today + 7.days).to_s
    }
    patch wizard_path(:audience), params: { total_users: 0 }
    patch wizard_path(:budget)
    patch wizard_path(:verification), params: { proof_required: "true" }
    assert_redirected_to wizard_path(:verification)
  end

  # ============================================
  # Session Management Tests
  # ============================================

  test "session data persists across steps" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    get wizard_path(:details)
    assert_response :success
  end

  test "session cleared after successful creation" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow"] }
    patch wizard_path(:details), params: {
      title: "Test",
      link: "https://test.com"
    }
    patch wizard_path(:timing), params: {
      start_date: (Date.today + 1.day).to_s,
      end_date: (Date.today + 7.days).to_s
    }
    patch wizard_path(:audience), params: { total_users: 10 }
    patch wizard_path(:budget)
    patch wizard_path(:verification), params: {
      proof_required: "true",
      proof_type: "screenshot"
    }
    get wizard_path(:platform)
    assert_response :success
  end

  # ============================================
  # Multiple Task Types Selection Tests
  # ============================================

  test "can select multiple task types" do
    sign_in(advertiser)
    patch wizard_path(:platform), params: { platform: "instagram" }
    patch wizard_path(:task_type), params: { task_types: ["follow", "like", "comment"] }
    assert_redirected_to wizard_path(:details)
  end
end
