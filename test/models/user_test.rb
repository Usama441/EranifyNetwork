require "test_helper"

class UserTest < ActiveSupport::TestCase
  # ==========================================
  # VALIDATION TESTS
  # ==========================================

  test "should not save user without first_name" do
    user = User.new(
      email: "test@example.com",
      password: "password123",
      last_name: "Doe",
      phone: "03001234567"
    )
    assert_not user.save, "Saved user without first_name"
    assert_includes user.errors[:first_name], "First name is required"
  end

  test "should not save user without last_name" do
    user = User.new(
      email: "test@example.com",
      password: "password123",
      first_name: "John",
      phone: "03001234567"
    )
    assert_not user.save, "Saved user without last_name"
    assert_includes user.errors[:last_name], "Last name is required"
  end

  test "should not save user without phone" do
    user = User.new(
      email: "test@example.com",
      password: "password123",
      first_name: "John",
      last_name: "Doe"
    )
    assert_not user.save, "Saved user without phone"
    assert_includes user.errors[:phone], "Phone number is required"
  end

  test "should not save user with invalid phone format" do
    user = User.new(
      email: "test@example.com",
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "invalid-phone"
    )
    assert_not user.save, "Saved user with invalid phone format"
    assert_includes user.errors[:phone], "Please enter a valid phone number"
  end

  test "should not save user with phone shorter than 10 digits" do
    user = User.new(
      email: "test@example.com",
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "123456789"
    )
    assert_not user.save, "Saved user with phone shorter than 10 digits"
    assert_includes user.errors[:phone], "Phone number must be between 10-15 digits"
  end

  test "should not save user with phone longer than 15 digits" do
    user = User.new(
      email: "test@example.com",
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "1234567890123456"
    )
    assert_not user.save, "Saved user with phone longer than 15 digits"
    assert_includes user.errors[:phone], "Phone number must be between 10-15 digits"
  end

  test "should save user with valid phone format" do
    user = User.new(
      email: "test_valid_phone@example.com",
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "03001234567"
    )
    assert user.save, "Did not save user with valid phone"
  end

  test "should not save user with duplicate email" do
    # Create first user
    User.create!(
      email: "duplicate@example.com",
      password: "password123",
      first_name: "First",
      last_name: "User",
      phone: "03001111111"
    )

    # Try to create second user with same email
    user = User.new(
      email: "duplicate@example.com",
      password: "password123",
      first_name: "Second",
      last_name: "User",
      phone: "03002222222"
    )
    assert_not user.save, "Saved user with duplicate email"
    assert user.errors[:email].any?, "No error for duplicate email"
  end

  test "should not save user without email" do
    user = User.new(
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "03001234567"
    )
    assert_not user.save, "Saved user without email"
  end

  test "should not save user with invalid email format" do
    user = User.new(
      email: "invalid-email",
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "03001234567"
    )
    assert_not user.save, "Saved user with invalid email format"
  end

  test "should not save user with password shorter than 6 characters" do
    user = User.new(
      email: "short_pass@example.com",
      password: "12345",
      first_name: "John",
      last_name: "Doe",
      phone: "03001234567"
    )
    assert_not user.save, "Saved user with password shorter than 6 characters"
  end

  # ==========================================
  # ROLE TESTS
  # ==========================================

  test "should default to earner role" do
    user = User.new(
      email: "default_role@example.com",
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "03001234567"
    )
    user.save!
    assert_equal "earner", user.role
  end

  test "should allow setting role to advertiser" do
    user = User.new(
      email: "advertiser@example.com",
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "03001234567",
      role: "advertiser"
    )
    user.save!
    assert_equal "advertiser", user.role
  end

  test "should allow setting role to admin" do
    user = User.new(
      email: "admin@example.com",
      password: "password123",
      first_name: "Admin",
      last_name: "User",
      phone: "03001234567",
      role: "admin"
    )
    user.save!
    assert_equal "admin", user.role
  end

  # ==========================================
  # VERIFICATION TESTS
  # ==========================================

  test "verified? should return false for unverified user" do
    user = User.new(
      email: "unverified@example.com",
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "03001234567"
    )
    user.save!
    assert_not user.verified?
  end

  test "verified? should return true for verified user" do
    user = User.new(
      email: "verified@example.com",
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "03001234567",
      verified_at: Time.current
    )
    user.save!
    assert user.verified?
  end

  test "should store verification code" do
    user = User.new(
      email: "code_test@example.com",
      password: "password123",
      first_name: "John",
      last_name: "Doe",
      phone: "03001234567",
      verification_code: "123456",
      code_sent_at: Time.current
    )
    user.save!
    assert_equal "123456", user.verification_code
    assert_not_nil user.code_sent_at
  end
end