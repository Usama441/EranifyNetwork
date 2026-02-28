require "test_helper"

class TaskActionTest < ActiveSupport::TestCase
  setup do
    @platform = Platform.create!(
      name: "instagram",
      display_name: "Instagram",
      active: true
    )
    
    @valid_attributes = {
      platform: @platform,
      action: "follow",
      display_name: "Follow Account",
      default_points: 5,
      action_type: "social"
    }
  end

  # ============================================
  # Validations Tests
  # ============================================

  test "should be valid with valid attributes" do
    task_action = TaskAction.new(@valid_attributes)
    assert task_action.valid?
  end

  test "should require action" do
    task_action = TaskAction.new(@valid_attributes.merge(action: nil))
    assert_not task_action.valid?
    assert_includes task_action.errors[:action], "can't be blank"
  end

  test "should require unique action scoped to platform" do
    TaskAction.create!(@valid_attributes)
    duplicate = TaskAction.new(@valid_attributes)
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:action], "has already been taken"
  end

  test "should allow same action for different platforms" do
    TaskAction.create!(@valid_attributes)
    
    other_platform = Platform.create!(name: "tiktok", display_name: "TikTok")
    other_task_action = TaskAction.new(@valid_attributes.merge(platform: other_platform))
    
    assert other_task_action.valid?
  end

  test "should require display_name" do
    task_action = TaskAction.new(@valid_attributes.merge(display_name: nil))
    assert_not task_action.valid?
    assert_includes task_action.errors[:display_name], "can't be blank"
  end

  test "should require default_points to be numeric" do
    task_action = TaskAction.new(@valid_attributes.merge(default_points: "abc"))
    assert_not task_action.valid?
    assert_includes task_action.errors[:default_points], "is not a number"
  end

  test "should require default_points to be >= 0" do
    task_action = TaskAction.new(@valid_attributes.merge(default_points: -1))
    assert_not task_action.valid?
    assert_includes task_action.errors[:default_points], "must be greater than or equal to 0"
  end

  test "should allow zero default_points" do
    task_action = TaskAction.new(@valid_attributes.merge(default_points: 0))
    assert task_action.valid?
  end

  # ============================================
  # Associations Tests
  # ============================================

  test "should belong to platform" do
    task_action = TaskAction.new(@valid_attributes)
    assert_equal @platform, task_action.platform
  end

  test "should require platform" do
    task_action = TaskAction.new(@valid_attributes.except(:platform))
    assert_not task_action.valid?
  end

  # ============================================
  # Scopes Tests
  # ============================================

  test "active scope should return only active task actions" do
    active = TaskAction.create!(@valid_attributes)
    inactive = TaskAction.create!(@valid_attributes.merge(action: "like", active: false, display_name: "Like"))
    
    active_actions = TaskAction.active
    assert_includes active_actions, active
    assert_not_includes active_actions, inactive
  end

  test "active scope should order by sort_order" do
    ta1 = TaskAction.create!(@valid_attributes.merge(action: "action1", sort_order: 3, display_name: "Action 1"))
    ta2 = TaskAction.create!(@valid_attributes.merge(action: "action2", sort_order: 1, display_name: "Action 2"))
    ta3 = TaskAction.create!(@valid_attributes.merge(action: "action3", sort_order: 2, display_name: "Action 3"))
    
    assert_equal ["action2", "action3", "action1"], TaskAction.active.pluck(:action)
  end

  test "for_platform scope should filter by platform name" do
    instagram_action = TaskAction.create!(@valid_attributes)
    
    tiktok = Platform.create!(name: "tiktok", display_name: "TikTok")
    tiktok_action = TaskAction.create!(
      platform: tiktok,
      action: "follow",
      display_name: "Follow",
      default_points: 5
    )
    
    instagram_actions = TaskAction.for_platform("instagram")
    assert_includes instagram_actions, instagram_action
    assert_not_includes instagram_actions, tiktok_action
  end

  test "for_platform scope should return empty array for unknown platform" do
    result = TaskAction.for_platform("unknown_platform")
    assert_equal [], result.to_a
  end

  # ============================================
  # Class Methods Tests
  # ============================================

  test "points_for should return correct default points" do
    TaskAction.create!(@valid_attributes)
    
    assert_equal 5, TaskAction.points_for("instagram", "follow")
  end

  test "points_for should return default of 5 for unknown action" do
    result = TaskAction.points_for("instagram", "unknown_action")
    assert_equal 5, result
  end

  test "actions_for_platform should return array of action names" do
    ta1 = TaskAction.create!(@valid_attributes)
    ta2 = TaskAction.create!(@valid_attributes.merge(action: "like", display_name: "Like"))
    
    actions = TaskAction.actions_for_platform("instagram")
    assert_includes actions, "follow"
    assert_includes actions, "like"
  end

  test "with_points_for_platform should return array of hashes with action, points, and display_name" do
    TaskAction.create!(@valid_attributes)
    
    result = TaskAction.with_points_for_platform("instagram")
    
    assert result.any? { |r| r[:action] == "follow" && r[:points] == 5 && r[:display_name] == "Follow Account" }
  end

  # ============================================
  # Seed Data Tests
  # ============================================

  test "seed_data should create task actions for all platforms" do
    # Clear existing platform from setup
    Platform.delete_all
    
    Platform.seed_data
    TaskAction.seed_data
    
    # Check Instagram actions
    instagram = Platform.find_by(name: "instagram")
    assert_not_nil instagram, "Instagram platform should exist"
    assert instagram.task_actions.where(action: "follow").exists?
    assert instagram.task_actions.where(action: "like").exists?
    assert instagram.task_actions.where(action: "comment").exists?
    
    # Check YouTube actions
    youtube = Platform.find_by(name: "youtube")
    assert_not_nil youtube, "YouTube platform should exist"
    assert youtube.task_actions.where(action: "subscribe").exists?
  end

  test "seed_data should not duplicate existing task actions" do
    Platform.seed_data
    TaskAction.seed_data
    count = TaskAction.count
    
    TaskAction.seed_data
    assert_equal count, TaskAction.count
  end

  # ============================================
  # Default Values Tests
  # ============================================

  test "should default active to true" do
    task_action = TaskAction.new(@valid_attributes.except(:active))
    assert task_action.active?
  end

  test "should default sort_order to 0" do
    task_action = TaskAction.new(@valid_attributes.except(:sort_order))
    assert_equal 0, task_action.sort_order
  end

  test "should default default_points to 5" do
    task_action = TaskAction.new(@valid_attributes.except(:default_points))
    assert_equal 5, task_action.default_points
  end

  # ============================================
  # Action Types Tests
  # ============================================

  test "should have ACTION_TYPES constant" do
    assert TaskAction::ACTION_TYPES.is_a?(Hash)
    assert_equal "Social Engagement", TaskAction::ACTION_TYPES["social"]
    assert_equal "App Interaction", TaskAction::ACTION_TYPES["app"]
    assert_equal "Content Creation", TaskAction::ACTION_TYPES["content"]
    assert_equal "Website Visit", TaskAction::ACTION_TYPES["visit"]
  end
end