# frozen_string_literal: true

FactoryBot.define do
  factory :instagram_verification do
    task_completion
    status { 'completed' }
    review_status { 'pending' }
    auto_approve_at { 6.hours.from_now }
    confidence_score { 0.75 }
    following_detected { true }
    
    # Attach a sample screenshot
    after(:build) do |verification|
      verification.screenshot.attach(
        io: StringIO.new('fake image content'),
        filename: 'test_screenshot.png',
        content_type: 'image/png'
      ) unless verification.screenshot.attached?
    end
    
    trait :pending_review do
      review_status { 'pending' }
    end
    
    trait :approved do
      review_status { 'approved' }
      reviewed_at { Time.current }
    end
    
    trait :rejected do
      review_status { 'rejected' }
      reviewed_at { Time.current }
      error_message { 'Manual rejection by advertiser' }
    end
    
    trait :high_confidence do
      confidence_score { 0.90 }
      following_detected { true }
    end
    
    trait :low_confidence do
      confidence_score { 0.40 }
      following_detected { false }
    end
    
    trait :processing do
      status { 'processing' }
    end
    
    trait :failed do
      status { 'failed' }
      error_message { 'Screenshot analysis failed' }
    end
  end
end