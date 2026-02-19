require "test_helper"

class Users::RegistrationsControllerTest < ActionDispatch::IntegrationTest
  # ==========================================
  # SETUP
  # ==========================================
  
  setup do
    @valid_params = {
      email: "test@example.com",
      password: "password123",
      password_confirmation: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "03001234567",
      role: "earner"
    }
  end

  # ==========================================
  # SUCCESSFUL REGISTRATION TESTS
  # ==========================================

  test "should create user with valid params" do
    post user_registration_path, params: { user: @valid_params }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert json_response["success"]
    assert_equal "test@example.com", json_response["email"]
  end

  test "should send verification email after registration" do
    assert_difference "ActionMailer::Base.deliveries.size", 1 do
      post user_registration_path, params: { user: @valid_params }, as: :json
    end
    
    email = ActionMailer::Base.deliveries.last
    assert_equal "Verify Your Email - EarnifyNetwork", email.subject
  end

  test "should store user_id in session after registration" do
    post user_registration_path, params: { user: @valid_params }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not_nil session["verify_user_id"]
  end

  test "should create earner role by default" do
    params = @valid_params.except(:role)
    post user_registration_path, params: { user: params }, as: :json
    
    user = User.find_by(email: "test@example.com")
    assert_equal "earner", user.role
  end

  test "should create advertiser role when specified" do
    params = @valid_params.merge(role: "advertiser")
    post user_registration_path, params: { user: params }, as: :json
    
    user = User.find_by(email: "test@example.com")
    assert_equal "advertiser", user.role
  end

  test "should generate 6 digit verification code" do
    post user_registration_path, params: { user: @valid_params }, as: :json
    
    user = User.find_by(email: "test@example.com")
    assert_not_nil user.verification_code
    assert_equal 6, user.verification_code.length
    assert_match /\A\d{6}\z/, user.verification_code
  end

  # ==========================================
  # DUPLICATE EMAIL TESTS
  # ==========================================

  test "should not create user with duplicate email" do
    # Create first user
    User.create!(
      email: "test@example.com",
      password: "password123",
      first_name: "First",
      last_name: "User",
      phone: "03001111111",
      verified_at: Time.current
    )

    # Try to create second user with same email
    post user_registration_path, params: { user: @valid_params }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not json_response["success"]
    assert_includes json_response["errors"].first, "already registered"
  end

  test "should not send email for duplicate email" do
    # Create first user
    User.create!(
      email: "test@example.com",
      password: "password123",
      first_name: "First",
      last_name: "User",
      phone: "03001111111"
    )

    # Try to create second user - should NOT send email
    assert_no_difference "ActionMailer::Base.deliveries.size" do
      post user_registration_path, params: { user: @valid_params }, as: :json
    end
  end

  # ==========================================
  # VALIDATION ERROR TESTS
  # ==========================================

  test "should return error for missing first_name" do
    params = @valid_params.except(:first_name)
    post user_registration_path, params: { user: params }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"]
    assert_includes json_response["error_fields"], "first_name"
  end

  test "should return error for missing last_name" do
    params = @valid_params.except(:last_name)
    post user_registration_path, params: { user: params }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"]
    assert_includes json_response["error_fields"], "last_name"
  end

  test "should return error for missing phone" do
    params = @valid_params.except(:phone)
    post user_registration_path, params: { user: params }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"]
    assert_includes json_response["error_fields"], "phone"
  end

  test "should return error for invalid phone format" do
    params = @valid_params.merge(phone: "invalid")
    post user_registration_path, params: { user: params }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"]
    assert_includes json_response["error_fields"], "phone"
  end

  test "should return error for password confirmation mismatch" do
    params = @valid_params.merge(password_confirmation: "different123")
    post user_registration_path, params: { user: params }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"]
    assert json_response["errors"].any? { |e| e.include?("Password confirmation") }
  end

  test "should return error for short password" do
    params = @valid_params.merge(password: "12345", password_confirmation: "12345")
    post user_registration_path, params: { user: params }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"]
    assert json_response["errors"].any? { |e| e.include?("Password") }
  end

  test "should return multiple errors for multiple invalid fields" do
    params = {
      email: "invalid-email",
      password: "123",
      password_confirmation: "different",
      first_name: "",
      last_name: "",
      phone: "invalid"
    }
    post user_registration_path, params: { user: params }, as: :json
    
    json_response = JSON.parse(response.body)
    assert_not json_response["success"]
    assert json_response["errors"].count >= 3, "Should have multiple errors"
  end

  # ==========================================
  # USER NOT SIGNED IN AFTER REGISTRATION
  # ==========================================

  test "should not sign in user after registration (must verify first)" do
    post user_registration_path, params: { user: @valid_params }, as: :json
    
    # User should NOT be signed in
    get earner_dashboard_path
    assert_redirected_to new_user_session_path
  end
end