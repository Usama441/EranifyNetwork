FactoryBot.define do
  factory :platform do
    name { Faker::Internet.domain_word }
    display_name { Faker::Company.name }
    gradient { Faker::Color.hex_color }
    color { Faker::Color.hex_color }
    active { true }
    sort_order { Faker::Number.between(from: 1, to: 10) }
    
    trait :instagram do
      name { 'instagram' }
      display_name { 'Instagram' }
      gradient { '#f09433' }
      color { '#E1306C' }
    end
    
    trait :youtube do
      name { 'youtube' }
      display_name { 'YouTube' }
      gradient { '#FF0000' }
      color { '#FF0000' }
    end
    
    trait :inactive do
      active { false }
    end
    
    factory :instagram_platform, traits: [:instagram]
    factory :youtube_platform, traits: [:youtube]
  end
end