FactoryBot.define do
  factory :user do
    email { Faker::Internet.email }
    password { 'password123' }
    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
    phone { "03#{Faker::Number.number(digits: 9)}" }
    role { 'earner' }
    verified_at { Time.current }
    
    after(:create) do |user|
      Wallet.find_or_create_by!(user: user) { |w| w.balance = 0 }
    end
    
    trait :advertiser do
      role { 'advertiser' }
      after(:create) do |user|
        Wallet.find_or_create_by!(user: user) { |w| w.balance = 1000 }
      end
    end
    
    trait :admin do
      role { 'admin' }
    end
    
    trait :unverified do
      verified_at { nil }
      verification_code { '123456' }
      code_sent_at { Time.current }
    end
    
    factory :advertiser do
      role { 'advertiser' }
      after(:create) do |user|
        Wallet.find_or_create_by!(user: user) { |w| w.balance = 1000 }
      end
    end
    
    factory :admin, traits: [:admin]
  end
end