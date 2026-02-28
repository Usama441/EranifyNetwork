FactoryBot.define do
  factory :task_action do
    platform
    action { Faker::Lorem.word }
    display_name { Faker::Lorem.words(number: 2).join(' ').titleize }
    default_points { Faker::Number.between(from: 1, to: 10) }
    action_type { 'social' }
    active { true }
    sort_order { Faker::Number.between(from: 1, to: 10) }
    
    trait :follow do
      action { 'follow' }
      display_name { 'Follow Account' }
      default_points { 5 }
    end
    
    trait :like do
      action { 'like' }
      display_name { 'Like Post' }
      default_points { 3 }
    end
    
    trait :comment do
      action { 'comment' }
      display_name { 'Comment' }
      default_points { 4 }
    end
    
    trait :inactive do
      active { false }
    end
  end
end