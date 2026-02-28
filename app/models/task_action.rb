class TaskAction < ApplicationRecord
  # Associations
  belongs_to :platform
  
  # Callbacks
  after_commit :clear_cost_cache

  # Scopes
  scope :active, -> { where(active: true).order(:sort_order) }
  scope :for_platform, ->(platform_name) { joins(:platform).where(platforms: { name: platform_name }).active }
  scope :ordered, -> { order(:sort_order) }
  
  # Validations
  validates :action, presence: true, uniqueness: { scope: :platform_id }
  validates :display_name, presence: true
  validates :default_points, numericality: { greater_than_or_equal_to: 0 }
  
  # Action types for categorization
  ACTION_TYPES = {
    'social' => 'Social Engagement',
    'app' => 'App Interaction',
    'content' => 'Content Creation',
    'visit' => 'Website Visit'
  }.freeze
  
  # Seed all task actions for all platforms
  def self.seed_data
    return if TaskAction.exists?
    
    # Get all platforms
    platforms = Platform.all.index_by(&:name)
    
    # Define actions per platform with their default points
    actions_data = {
      'instagram' => [
        { action: 'follow', display_name: 'Follow Account', default_points: 5, action_type: 'social', sort_order: 1 },
        { action: 'like', display_name: 'Like Post', default_points: 3, action_type: 'social', sort_order: 2 },
        { action: 'comment', display_name: 'Comment on Post', default_points: 8, action_type: 'content', sort_order: 3 },
        { action: 'share', display_name: 'Share Post', default_points: 10, action_type: 'social', sort_order: 4 },
        { action: 'save', display_name: 'Save Post', default_points: 4, action_type: 'social', sort_order: 5 },
        { action: 'story_view', display_name: 'View Story', default_points: 3, action_type: 'social', sort_order: 6 }
      ],
      'tiktok' => [
        { action: 'follow', display_name: 'Follow Account', default_points: 5, action_type: 'social', sort_order: 1 },
        { action: 'like', display_name: 'Like Video', default_points: 3, action_type: 'social', sort_order: 2 },
        { action: 'comment', display_name: 'Comment on Video', default_points: 8, action_type: 'content', sort_order: 3 },
        { action: 'share', display_name: 'Share Video', default_points: 10, action_type: 'social', sort_order: 4 },
        { action: 'video_view', display_name: 'Watch Video', default_points: 4, action_type: 'visit', sort_order: 5 }
      ],
      'youtube' => [
        { action: 'subscribe', display_name: 'Subscribe Channel', default_points: 12, action_type: 'social', sort_order: 1 },
        { action: 'like', display_name: 'Like Video', default_points: 3, action_type: 'social', sort_order: 2 },
        { action: 'comment', display_name: 'Comment on Video', default_points: 8, action_type: 'content', sort_order: 3 },
        { action: 'share', display_name: 'Share Video', default_points: 10, action_type: 'social', sort_order: 4 },
        { action: 'video_view', display_name: 'Watch Video', default_points: 4, action_type: 'visit', sort_order: 5 }
      ],
      'facebook' => [
        { action: 'follow', display_name: 'Follow Page', default_points: 5, action_type: 'social', sort_order: 1 },
        { action: 'like', display_name: 'Like Post', default_points: 3, action_type: 'social', sort_order: 2 },
        { action: 'comment', display_name: 'Comment on Post', default_points: 8, action_type: 'content', sort_order: 3 },
        { action: 'share', display_name: 'Share Post', default_points: 10, action_type: 'social', sort_order: 4 },
        { action: 'page_like', display_name: 'Like Page', default_points: 6, action_type: 'social', sort_order: 5 }
      ],
      'twitter' => [
        { action: 'follow', display_name: 'Follow Account', default_points: 5, action_type: 'social', sort_order: 1 },
        { action: 'like', display_name: 'Like Tweet', default_points: 3, action_type: 'social', sort_order: 2 },
        { action: 'retweet', display_name: 'Retweet', default_points: 10, action_type: 'social', sort_order: 3 },
        { action: 'comment', display_name: 'Reply to Tweet', default_points: 8, action_type: 'content', sort_order: 4 }
      ],
      'linkedin' => [
        { action: 'follow', display_name: 'Follow Company', default_points: 5, action_type: 'social', sort_order: 1 },
        { action: 'like', display_name: 'Like Post', default_points: 3, action_type: 'social', sort_order: 2 },
        { action: 'comment', display_name: 'Comment on Post', default_points: 8, action_type: 'content', sort_order: 3 },
        { action: 'share', display_name: 'Share Post', default_points: 10, action_type: 'social', sort_order: 4 }
      ],
      'website' => [
        { action: 'visit', display_name: 'Visit Website', default_points: 2, action_type: 'visit', sort_order: 1 },
        { action: 'signup', display_name: 'Sign Up', default_points: 20, action_type: 'app', sort_order: 2 },
        { action: 'download', display_name: 'Download', default_points: 15, action_type: 'app', sort_order: 3 },
        { action: 'review', display_name: 'Write Review', default_points: 15, action_type: 'content', sort_order: 4 }
      ],
      'android' => [
        { action: 'install', display_name: 'Install App', default_points: 25, action_type: 'app', sort_order: 1 },
        { action: 'rate', display_name: 'Rate App', default_points: 10, action_type: 'social', sort_order: 2 },
        { action: 'review', display_name: 'Write Review', default_points: 15, action_type: 'content', sort_order: 3 }
      ],
      'ios' => [
        { action: 'install', display_name: 'Install App', default_points: 25, action_type: 'app', sort_order: 1 },
        { action: 'rate', display_name: 'Rate App', default_points: 10, action_type: 'social', sort_order: 2 },
        { action: 'review', display_name: 'Write Review', default_points: 15, action_type: 'content', sort_order: 3 }
      ],
      'google_maps' => [
        { action: 'review', display_name: 'Write Review', default_points: 15, action_type: 'content', sort_order: 1 },
        { action: 'rate', display_name: 'Rate Business', default_points: 10, action_type: 'social', sort_order: 2 },
        { action: 'photo_upload', display_name: 'Upload Photo', default_points: 12, action_type: 'content', sort_order: 3 }
      ]
    }
    
    # Create task actions for each platform
    actions_data.each do |platform_name, actions|
      platform = platforms[platform_name]
      next unless platform
      
      actions.each do |action_data|
        create!(
          platform: platform,
          **action_data
        )
      end
    end
  end
  
  # Get default points for an action on a platform
  def self.points_for(platform_name, action_name)
    for_platform(platform_name).find_by(action: action_name)&.default_points || 5
  end
  
  # Get all actions for a platform as array of action names
  def self.actions_for_platform(platform_name)
    for_platform(platform_name).pluck(:action)
  end
  
  # Get all actions with points for a platform
  def self.with_points_for_platform(platform_name)
    for_platform(platform_name).pluck(:action, :default_points, :display_name).map do |action, points, display|
      { action: action, points: points, display_name: display }
    end
  end

  private

  # Clear campaign cost rates cache when task action changes
  def clear_cost_cache
    Campaign::CostCalculator.clear_cache
  end
end
