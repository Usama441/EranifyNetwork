require "test_helper"

class LoginFlowTest < ActionDispatch::IntegrationTest
  # ==========================================
  # SETUP
  # ==========================================
  
  setup do
    @earner = create_verified_user(email: "earner_login@example.com", role: "earner")
    @advertiser = create_verified_user(email: "advertiser_login@example.com", role: "advertiser")
  end

  # ==========================================
  # LOGIN WITH VALID CREDENTIALS TESTS
  # ==========================================

  test "should login with valid earner credentials" do
    post user_session_path, params: {
      user: {
        email: "earner_login@example.com",
        password: "password123"
      }
    }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert json_response["success"], "Login should succeed: #{json_response.inspect}"
    assert_equal "Login successful!", json_response["message"]
    assert_equal earner_dashboard_path, json_response["redirect"]
  end

  test "should login with valid advertiser credentials" do
    post user_session_path, params: {
      user: {
        email: "advertiser_login@example.com",
        password: "password123"
      }
    }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert json_response["success"], "Login should succeed: #{json_response.inspect}"
    assert_equal "Login successful!", json_response["message"]
    assert_equal advertiser_dashboard_path, json_response["redirect"]
  end

  # ==========================================
  # LOGIN WITH INVALID CREDENTIALS TESTS
  # ==========================================

  test "should not login with invalid password" do
    post user_session_path, params: {
      user: {
        email: "earner_login@example.com",
        password: "wrongpassword"
      }
    }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not json_response["success"], "Login should fail"
    assert_includes json_response["error"], "Invalid"
  end

  test "should not login with non-existent email" do
    post user_session_path, params: {
      user: {
        email: "nonexistent@example.com",
        password: "password123"
      }
    }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not json_response["success"], "Login should fail"
    assert_includes json_response["error"], "Invalid"
  end

  test "should not login with blank email" do
    post user_session_path, params: {
      user: {
        email: "",
        password: "password123"
      }
    }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not json_response["success"], "Login should fail"
  end

  test "should not login with blank password" do
    post user_session_path, params: {
      user: {
        email: "earner_login@example.com",
        password: ""
      }
    }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not json_response["success"], "Login should fail"
  end

  # ==========================================
  # UNVERIFIED USER LOGIN TESTS
  # ==========================================

  test "should not login unverified user and should request verification" do
    unverified = create_unverified_user(email: "unverified_login@example.com")
    
    post user_session_path, params: {
      user: {
        email: "unverified_login@example.com",
        password: "password123"
      }
    }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not json_response["success"], "Login should fail for unverified user"
    assert json_response["needs_verification"], "Should indicate needs verification"
    assert_equal "unverified_login@example.com", json_response["email"]
  end

  # ==========================================
  # CASE SENSITIVITY TESTS
  # ==========================================

  test "should login with email in different case" do
    post user_session_path, params: {
      user: {
        email: "EARNER_LOGIN@EXAMPLE.COM",
        password: "password123"
      }
    }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert json_response["success"], "Login should succeed with uppercase email"
  end

  test "should login with email with extra whitespace" do
    post user_session_path, params: {
      user: {
        email: "  earner_login@example.com  ",
        password: "password123"
      }
    }, as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert json_response["success"], "Login should succeed with trimmed email"
  end

  # ==========================================
  # DASHBOARD ACCESS TESTS
  # ==========================================

  test "earner should access earner dashboard after login" do
    # Login using standard form post (maintains session)
    post user_session_path, params: {
      user: {
        email: "earner_login@example.com",
        password: "password123"
      }
    }
    
    # Should redirect to earner dashboard
    assert_redirected_to earner_dashboard_path
    
    # Follow redirect
    follow_redirect!
    assert_response :success
    # Check for dashboard content (earner dashboard uses h2.topbar-title)
    assert_select "h2.topbar-title", "Dashboard"
  end

  test "advertiser should access advertiser dashboard after login" do
    # Login using standard form post (maintains session)
    post user_session_path, params: {
      user: {
        email: "advertiser_login@example.com",
        password: "password123"
      }
    }
    
    # Should redirect to advertiser dashboard
    assert_redirected_to advertiser_dashboard_path
    
    # Follow redirect
    follow_redirect!
    assert_response :success
    # Check for dashboard content (advertiser dashboard uses h1)
    assert_select "h1", "Advertiser Dashboard"
  end

  test "earner should not access advertiser dashboard" do
    # Login as earner
    post user_session_path, params: {
      user: {
        email: "earner_login@example.com",
        password: "password123"
      }
    }, as: :json
    
    assert_response :success
    
    # Try to access advertiser dashboard - should be redirected
    get advertiser_dashboard_path
    assert_redirected_to root_path
  end

  test "advertiser should not access earner dashboard" do
    # Login as advertiser
    post user_session_path, params: {
      user: {
        email: "advertiser_login@example.com",
        password: "password123"
      }
    }, as: :json
    
    assert_response :success
    
    # Try to access earner dashboard - should be redirected
    get earner_dashboard_path
    assert_redirected_to root_path
  end

  # ==========================================
  # UNAUTHENTICATED ACCESS TESTS
  # ==========================================

  test "should not access earner dashboard without login" do
    get earner_dashboard_path
    assert_redirected_to new_user_session_path
  end

  test "should not access advertiser dashboard without login" do
    get advertiser_dashboard_path
    assert_redirected_to new_user_session_path
  end

  # ==========================================
  # LOGOUT TESTS
  # ==========================================

  test "should logout successfully" do
    # Login first
    post user_session_path, params: {
      user: {
        email: "earner_login@example.com",
        password: "password123"
      }
    }, as: :json
    
    assert_response :success
    
    # Logout
    delete destroy_user_session_path
    assert_redirected_to root_path
    
    # Try to access dashboard after logout
    get earner_dashboard_path
    assert_redirected_to new_user_session_path
  end
end