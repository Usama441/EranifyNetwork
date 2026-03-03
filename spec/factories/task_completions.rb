# frozen_string_literal: true

FactoryBot.define do
  factory :task_completion do
    user
    task
    status { 'pending' }
    completed_at { Time.current }
    
    trait :pending do
      status { 'pending' }
    end
    
    trait :approved do
      status { 'approved' }
      reviewed_at { Time.current }
      points_awarded { 10 }
      amount_awarded { 0.10 }
    end
    
    trait :rejected do
      status { 'rejected' }
      reviewed_at { Time.current }
      rejection_reason { 'Invalid proof' }
    end
    
    trait :with_instagram_verification do
      after(:create) do |task_completion|
        create(:instagram_verification, task_completion: task_completion)
      end
    end
  end
end