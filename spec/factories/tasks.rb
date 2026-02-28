FactoryBot.define do
  factory :task do
    title { Faker::Lorem.sentence(word_count: 3) }
    description { Faker::Lorem.paragraph }
    instructions { Faker::Lorem.paragraph }
    task_type { 'social' }
    platform { 'instagram' }
    url { Faker::Internet.url }
    reward_points { Faker::Number.between(from: 1, to: 10) }
    status { 'active' }
    advertiser
    
    trait :active do
      status { 'active' }
    end
    
    trait :paused do
      status { 'paused' }
    end
    
    trait :completed do
      status { 'completed' }
    end
    
    trait :with_dates do
      start_date { 1.day.from_now }
      end_date { 7.days.from_now }
    end
    
    trait :with_budget do
      total_budget { 500 }
      budget_per_action { 5 }
      max_users { 100 }
    end
  end
end