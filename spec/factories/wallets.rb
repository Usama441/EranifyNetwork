FactoryBot.define do
  factory :wallet do
    user
    balance { 1000 }
    
    trait :empty do
      balance { 0 }
    end
    
    trait :with_balance do
      balance { Faker::Number.between(from: 100, to: 10000) }
    end
  end
end