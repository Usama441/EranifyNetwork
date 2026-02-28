require "test_helper"

class PlatformTest < ActiveSupport::TestCase
  setup do
    @valid_attributes = {
      name: "instagram",
      display_name: "Instagram",
      gradient: "linear-gradient(45deg, #f09433)",
      color: "#e1306c",
      sort_order: 1
    }
  end

  # ============================================
  # Validations Tests
  # ============================================

  test "should be valid with valid attributes" do
    platform = Platform.new(@valid_attributes)
    assert platform.valid?
  end

  test "should require name" do
    platform = Platform.new(@valid_attributes.merge(name: nil))
    assert_not platform.valid?
    assert_includes platform.errors[:name], "can't be blank"
  end

  test "should require unique name" do
    Platform.create!(@valid_attributes)
    duplicate = Platform.new(@valid_attributes.merge(display_name: "Instagram 2"))
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:name], "has already been taken"
  end

  test "should require display_name" do
    platform = Platform.new(@valid_attributes.merge(display_name: nil))
    assert_not platform.valid?
    assert_includes platform.errors[:display_name], "can't be blank"
  end

  # ============================================
  # Callbacks Tests
  # ============================================

  test "should downcase name before save" do
    platform = Platform.create!(@valid_attributes.merge(name: "INSTAGRAM"))
    assert_equal "instagram", platform.name
  end

  test "should downcase mixed case name" do
    platform = Platform.create!(@valid_attributes.merge(name: "TikTok"))
    assert_equal "tiktok", platform.name
  end

  # ============================================
  # Scopes Tests
  # ============================================

  test "active scope should return only active platforms" do
    active = Platform.create!(@valid_attributes.merge(name: "active1", active: true))
    inactive = Platform.create!(@valid_attributes.merge(name: "inactive1", active: false, display_name: "Inactive"))
    
    active_platforms = Platform.active
    assert_includes active_platforms, active
    assert_not_includes active_platforms, inactive
  end

  test "active scope should order by sort_order" do
    p1 = Platform.create!(@valid_attributes.merge(name: "platform1", sort_order: 3))
    p2 = Platform.create!(@valid_attributes.merge(name: "platform2", sort_order: 1))
    p3 = Platform.create!(@valid_attributes.merge(name: "platform3", sort_order: 2))
    
    assert_equal ["platform2", "platform3", "platform1"], Platform.active.pluck(:name)
  end

  test "ordered scope should order by sort_order" do
    p1 = Platform.create!(@valid_attributes.merge(name: "a_platform", sort_order: 5))
    p2 = Platform.create!(@valid_attributes.merge(name: "b_platform", sort_order: 2))
    p3 = Platform.create!(@valid_attributes.merge(name: "c_platform", sort_order: 8))
    
    assert_equal ["b_platform", "a_platform", "c_platform"], Platform.ordered.pluck(:name)
  end

  # ============================================
  # Associations Tests
  # ============================================

  test "should have many task_actions" do
    platform = Platform.create!(@valid_attributes)
    assert_respond_to platform, :task_actions
    
    task_action = platform.task_actions.create!(
      action: "follow",
      display_name: "Follow Account",
      default_points: 5
    )
    
    assert_includes platform.task_actions, task_action
  end

  test "should destroy task_actions when platform destroyed" do
    platform = Platform.create!(@valid_attributes)
    task_action = platform.task_actions.create!(
      action: "follow",
      display_name: "Follow Account",
      default_points: 5
    )
    
    platform.destroy
    assert_not TaskAction.exists?(task_action.id)
  end

  # ============================================
  # Class Methods Tests
  # ============================================

  test "for_select should return array of display_name and name" do
    p1 = Platform.create!(@valid_attributes)
    p2 = Platform.create!(@valid_attributes.merge(name: "tiktok", display_name: "TikTok", sort_order: 2))
    
    result = Platform.for_select
    assert_includes result, ["Instagram", "instagram"]
    assert_includes result, ["TikTok", "tiktok"]
  end

  test "for_select should only return active platforms" do
    active = Platform.create!(@valid_attributes)
    inactive = Platform.create!(@valid_attributes.merge(name: "inactive", display_name: "Inactive", active: false))
    
    result = Platform.for_select
    assert_includes result, ["Instagram", "instagram"]
    assert_not_includes result, ["Inactive", "inactive"]
  end

  # ============================================
  # Seed Data Tests
  # ============================================

  test "seed_data should create all platforms" do
    Platform.seed_data
    
    assert Platform.exists?(name: "instagram")
    assert Platform.exists?(name: "tiktok")
    assert Platform.exists?(name: "youtube")
    assert Platform.exists?(name: "facebook")
    assert Platform.exists?(name: "twitter")
    assert Platform.exists?(name: "linkedin")
    assert Platform.exists?(name: "website")
    assert Platform.exists?(name: "android")
    assert Platform.exists?(name: "ios")
    assert Platform.exists?(name: "google_maps")
  end

  test "seed_data should not duplicate existing platforms" do
    Platform.seed_data
    count = Platform.count
    
    Platform.seed_data
    assert_equal count, Platform.count
  end

  # ============================================
  # Default Values Tests
  # ============================================

  test "should default active to true" do
    platform = Platform.new(@valid_attributes.except(:active))
    assert platform.active?
  end

  test "should default sort_order to 0" do
    platform = Platform.new(@valid_attributes.except(:sort_order))
    assert_equal 0, platform.sort_order
  end

  test "should default color to blue" do
    platform = Platform.new(@valid_attributes.except(:color))
    assert_equal "#3b82f6", platform.color
  end
end