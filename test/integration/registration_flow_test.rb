require "test_helper"

class RegistrationFlowTest < ActionDispatch::IntegrationTest
  # ==========================================
  # SETUP
  # ==========================================
  
  setup do
    @valid_user_params = {
      email: "flow_test@example.com",
      password: "password123",
      password_confirmation: "password123",
      first_name: "Test",
      last_name: "User",
      phone: "03001234567",
      role: "earner"
    }
  end

  # ==========================================
  # COMPLETE REGISTRATION FLOW TESTS
  # ==========================================

  test "complete registration flow with verification" do
    # Step 1: Register user
    post user_registration_path, params: { user: @valid_user_params }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert json_response["success"], "Registration should succeed"
    
    user = User.find_by(email: "flow_test@example.com")
    assert_not_nil user, "User should be created"
    assert_not user.verified?, "User should not be verified yet"
    
    # Step 2: Verify the code
    verification_code = user.verification_code
    assert_not_nil verification_code, "Verification code should be set"
    
    post verify_code_path, params: { verification_code: verification_code }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert json_response["success"], "Verification should succeed"
    
    user.reload
    assert user.verified?, "User should now be verified"
    assert_nil user.verification_code, "Verification code should be cleared"
    
    # Step 3: User should be able to access dashboard now
    follow_redirect!
    assert_equal earner_dashboard_path, path
  end

  test "registration with duplicate email should show error" do
    # Create existing user
    User.create!(
      email: "flow_test@example.com",
      password: "password123",
      first_name: "Existing",
      last_name: "User",
      phone: "03001111111",
      verified_at: Time.current
    )
    
    # Try to register with same email
    post user_registration_path, params: { user: @valid_user_params }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not json_response["success"], "Registration should fail"
    assert_includes json_response["errors"].first, "already registered"
  end

  test "cannot login without verification" do
    # Create unverified user
    user = User.create!(
      email: "unverified@example.com",
      password: "password123",
      first_name: "Unverified",
      last_name: "User",
      phone: "03001111111"
    )
    
    # Try to login
    post user_session_path, params: {
      user: {
        email: "unverified@example.com",
        password: "password123"
      }
    }, as: :json
    
    json_response = JSON.parse(response.body)
    assert json_response["needs_verification"], "Should indicate needs verification"
    
    # User should still not be signed in
    get earner_dashboard_path
    assert_redirected_to new_user_session_path
  end

  test "can login after verification" do
    # Create verified user
    User.create!(
      email: "verified@example.com",
      password: "password123",
      first_name: "Verified",
      last_name: "User",
      phone: "03001111111",
      verified_at: Time.current
    )
    
    # Login
    post user_session_path, params: {
      user: {
        email: "verified@example.com",
        password: "password123"
      }
    }, as: :json
    
    json_response = JSON.parse(response.body)
    assert json_response["success"], "Login should succeed"
  end

  # ==========================================
  # VERIFICATION CODE TESTS
  # ==========================================

  test "invalid verification code should show error" do
    # Register user
    post user_registration_path, params: { user: @valid_user_params }, as: :json
    
    # Try with wrong code
    post verify_code_path, params: { verification_code: "000000" }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"], "Verification should fail"
    assert_includes json_response["error"], "Invalid"
  end

  test "expired verification code should show error" do
    # Register user
    post user_registration_path, params: { user: @valid_user_params }, as: :json
    
    user = User.find_by(email: "flow_test@example.com")
    # Make code expired (sent 20 minutes ago)
    user.update!(code_sent_at: 20.minutes.ago)
    
    # Try with correct but expired code
    post verify_code_path, params: { verification_code: user.verification_code }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"], "Verification should fail"
    assert_includes json_response["error"], "expired"
  end

  test "can resend verification code" do
    # Register user
    post user_registration_path, params: { user: @valid_user_params }, as: :json
    
    user = User.find_by(email: "flow_test@example.com")
    original_code = user.verification_code
    
    # Wait a bit to avoid cooldown
    travel 2.minutes
    
    # Resend code
    post resend_code_path, as: :json
    
    json_response = JSON.parse(response.body)
    assert json_response["success"], "Resend should succeed"
    
    user.reload
    assert_not_equal original_code, user.verification_code, "Code should be different"
  end

  # ==========================================
  # ROLE-BASED REDIRECT TESTS
  # ==========================================

  test "earner should redirect to earner dashboard after verification" do
    params = @valid_user_params.merge(role: "earner")
    post user_registration_path, params: { user: params }, as: :json
    
    user = User.find_by(email: "flow_test@example.com")
    post verify_code_path, params: { verification_code: user.verification_code }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_equal earner_dashboard_path, json_response["redirect"]
  end

  test "advertiser should redirect to advertiser dashboard after verification" do
    params = @valid_user_params.merge(role: "advertiser", email: "adv_test@example.com")
    post user_registration_path, params: { user: params }, as: :json
    
    user = User.find_by(email: "adv_test@example.com")
    post verify_code_path, params: { verification_code: user.verification_code }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_equal advertiser_dashboard_path, json_response["redirect"]
  end

  # ==========================================
  # SESSION RECOVERY TESTS
  # ==========================================

  test "can request verification by email if session lost" do
    # Create unverified user
    user = User.create!(
      email: "recovery@example.com",
      password: "password123",
      first_name: "Recovery",
      last_name: "User",
      phone: "03001111111",
      verification_code: "123456",
      code_sent_at: 2.minutes.ago
    )
    
    # Request new code by email
    post request_verification_path, params: { email: "recovery@example.com" }, as: :json
    
    json_response = JSON.parse(response.body)
    assert json_response["success"], "Should be able to request new code"
    assert_equal "recovery@example.com", json_response["email"]
  end

  test "cannot request verification for non-existent email" do
    post request_verification_path, params: { email: "nonexistent@example.com" }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"]
    assert_includes json_response["error"], "No account found"
  end

  test "cannot request verification for already verified user" do
    User.create!(
      email: "already_verified@example.com",
      password: "password123",
      first_name: "Verified",
      last_name: "User",
      phone: "03001111111",
      verified_at: Time.current
    )
    
    post request_verification_path, params: { email: "already_verified@example.com" }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"]
    assert_includes json_response["error"], "already verified"
  end
end