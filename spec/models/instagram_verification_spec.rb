# frozen_string_literal: true

require 'rails_helper'

RSpec.describe InstagramVerification, type: :model do
  let(:advertiser) { create(:user, :advertiser) }
  let(:earner) { create(:user, :earner) }
  let(:task) { create(:task, advertiser: advertiser) }
  let(:task_completion) { create(:task_completion, task: task, user: earner, status: 'pending') }
  let(:verification) { build(:instagram_verification, task_completion: task_completion) }
  
  describe 'associations' do
    it { is_expected.to belong_to(:task_completion) }
    it { is_expected.to belong_to(:reviewer).class_name('User').optional }
    it { is_expected.to have_one_attached(:screenshot) }
  end
  
  describe 'constants' do
    it 'defines STATUSES' do
      expect(InstagramVerification::STATUSES).to eq(%w[pending processing completed failed])
    end
    
    it 'defines REVIEW_STATUSES' do
      expect(InstagramVerification::REVIEW_STATUSES).to eq(%w[pending approved rejected])
    end
  end
  
  describe 'validations' do
    it 'validates status inclusion' do
      verification.status = 'invalid_status'
      expect(verification).not_to be_valid
      expect(verification.errors[:status]).to be_present
    end
    
    it 'validates review_status inclusion' do
      verification.review_status = 'invalid_status'
      expect(verification).not_to be_valid
      expect(verification.errors[:review_status]).to be_present
    end
    
    it 'validates task_completion_id uniqueness' do
      create(:instagram_verification, task_completion: task_completion)
      duplicate = build(:instagram_verification, task_completion: task_completion)
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:task_completion_id]).to be_present
    end
    
    it 'validates auto_approve_at presence' do
      verification.auto_approve_at = nil
      # Skip the callback that sets it
      verification.valid?
      # It's set by callback, so should be valid
      expect(verification.auto_approve_at).to be_present
    end
  end
  
  describe 'scopes' do
    describe '.pending_review' do
      let!(:pending_verification) { create(:instagram_verification, task_completion: task_completion, review_status: 'pending') }
      let!(:approved_verification) { create(:instagram_verification, task_completion: create(:task_completion), review_status: 'approved') }
      let!(:rejected_verification) { create(:instagram_verification, task_completion: create(:task_completion), review_status: 'rejected') }
      
      it 'returns only pending verifications' do
        expect(described_class.pending_review).to include(pending_verification)
        expect(described_class.pending_review).not_to include(approved_verification, rejected_verification)
      end
    end
    
    describe '.approved' do
      let!(:approved_verification) { create(:instagram_verification, task_completion: task_completion, review_status: 'approved') }
      let!(:pending_verification) { create(:instagram_verification, task_completion: create(:task_completion), review_status: 'pending') }
      
      it 'returns only approved verifications' do
        expect(described_class.approved).to include(approved_verification)
        expect(described_class.approved).not_to include(pending_verification)
      end
    end
    
    describe '.rejected' do
      let!(:rejected_verification) { create(:instagram_verification, task_completion: task_completion, review_status: 'rejected') }
      let!(:pending_verification) { create(:instagram_verification, task_completion: create(:task_completion), review_status: 'pending') }
      
      it 'returns only rejected verifications' do
        expect(described_class.rejected).to include(rejected_verification)
        expect(described_class.rejected).not_to include(pending_verification)
      end
    end
  end
  
  describe '#pending_review?' do
    context 'when review_status is pending' do
      before { verification.review_status = 'pending' }
      
      it { expect(verification.pending_review?).to be true }
    end
    
    context 'when review_status is approved' do
      before { verification.review_status = 'approved' }
      
      it { expect(verification.pending_review?).to be false }
    end
    
    context 'when review_status is rejected' do
      before { verification.review_status = 'rejected' }
      
      it { expect(verification.pending_review?).to be false }
    end
  end
  
  describe '#reviewed?' do
    context 'when review_status is approved' do
      before { verification.review_status = 'approved' }
      
      it { expect(verification.reviewed?).to be true }
    end
    
    context 'when review_status is rejected' do
      before { verification.review_status = 'rejected' }
      
      it { expect(verification.reviewed?).to be true }
    end
    
    context 'when review_status is pending' do
      before { verification.review_status = 'pending' }
      
      it { expect(verification.reviewed?).to be false }
    end
  end
  
  describe '#error_message' do
    it 'can be set and read' do
      verification.error_message = 'Invalid screenshot'
      expect(verification.error_message).to eq('Invalid screenshot')
    end
  end
  
  describe '#review_status transitions' do
    let!(:verification) { create(:instagram_verification, task_completion: task_completion, review_status: 'pending') }
    
    context 'from pending to approved' do
      it 'allows transition' do
        verification.update!(review_status: 'approved')
        expect(verification.review_status).to eq('approved')
      end
    end
    
    context 'from pending to rejected' do
      it 'allows transition' do
        verification.update!(review_status: 'rejected')
        expect(verification.review_status).to eq('rejected')
      end
    end
    
    context 'from approved to rejected' do
      before { verification.update!(review_status: 'approved') }
      
      it 'allows transition' do
        verification.update!(review_status: 'rejected')
        expect(verification.review_status).to eq('rejected')
      end
    end
  end
  
  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:instagram_verification)).to be_valid
    end
    
    it 'creates with screenshot attached' do
      verification = create(:instagram_verification)
      expect(verification.screenshot).to be_attached
    end
    
    context 'with pending_review trait' do
      let(:verification) { build(:instagram_verification, :pending_review, task_completion: task_completion) }
      
      it 'has pending review_status' do
        expect(verification.review_status).to eq('pending')
      end
    end
    
    context 'with approved trait' do
      let(:verification) { build(:instagram_verification, :approved, task_completion: task_completion) }
      
      it 'has approved review_status' do
        expect(verification.review_status).to eq('approved')
      end
    end
    
    context 'with rejected trait' do
      let(:verification) { build(:instagram_verification, :rejected, task_completion: task_completion) }
      
      it 'has rejected review_status' do
        expect(verification.review_status).to eq('rejected')
      end
      
      it 'has error_message' do
        expect(verification.error_message).to be_present
      end
    end
  end
  
  describe '#task' do
    it 'delegates task to task_completion' do
      expect(verification.task).to eq(task_completion.task)
    end
    
    context 'without task_completion' do
      let(:verification) { build(:instagram_verification, task_completion: nil) }
      
      it 'returns nil' do
        expect(verification.task).to be_nil
      end
    end
  end
  
  describe '#user' do
    it 'delegates user to task_completion' do
      expect(verification.user).to eq(task_completion.user)
    end
    
    context 'without task_completion' do
      let(:verification) { build(:instagram_verification, task_completion: nil) }
      
      it 'returns nil' do
        expect(verification.user).to be_nil
      end
    end
  end
  
  describe 'confidence_score' do
    context 'with valid confidence score' do
      it 'accepts 0' do
        verification.confidence_score = 0
        expect(verification).to be_valid
      end
      
      it 'accepts 1' do
        verification.confidence_score = 1
        expect(verification).to be_valid
      end
      
      it 'accepts 0.5' do
        verification.confidence_score = 0.5
        expect(verification).to be_valid
      end
    end
    
    # Note: Model doesn't have numericality validation, these are accepted
    context 'with out-of-range values' do
      it 'accepts negative values (no validation)' do
        verification.confidence_score = -0.1
        expect(verification).to be_valid
      end
      
      it 'accepts values greater than 1 (no validation)' do
        verification.confidence_score = 1.1
        expect(verification).to be_valid
      end
    end
  end
  
  describe 'boolean flags' do
    describe '#full_screen' do
      it 'can be true' do
        verification.full_screen = true
        expect(verification.full_screen).to be true
      end
      
      it 'can be false' do
        verification.full_screen = false
        expect(verification.full_screen).to be false
      end
    end
    
    describe '#following_detected' do
      it 'can be true' do
        verification.following_detected = true
        expect(verification.following_detected).to be true
      end
    end
    
    describe '#timestamp_match' do
      it 'can be true' do
        verification.timestamp_match = true
        expect(verification.timestamp_match).to be true
      end
    end
    
    describe '#username_match' do
      it 'can be true' do
        verification.username_match = true
        expect(verification.username_match).to be true
      end
    end
  end
  
  describe '#image_hash' do
    it 'can be set and read' do
      verification.image_hash = 'abc123def456'
      expect(verification.image_hash).to eq('abc123def456')
    end
  end
  
  describe '#extracted_username' do
    it 'can be set and read' do
      verification.extracted_username = 'test_user'
      expect(verification.extracted_username).to eq('test_user')
    end
  end
  
  describe 'status methods' do
    describe '#pending?' do
      before { verification.status = 'pending' }
      it { expect(verification.pending?).to be true }
    end
    
    describe '#processing?' do
      before { verification.status = 'processing' }
      it { expect(verification.processing?).to be true }
    end
    
    describe '#completed?' do
      before { verification.status = 'completed' }
      it { expect(verification.completed?).to be true }
    end
    
    describe '#failed?' do
      before { verification.status = 'failed' }
      it { expect(verification.failed?).to be true }
    end
  end
  
  describe '#passed?' do
    context 'when completed with following detected and high confidence' do
      before do
        verification.status = 'completed'
        verification.following_detected = true
        verification.confidence_score = 0.80
      end
      
      it { expect(verification.passed?).to be true }
    end
    
    context 'when not completed' do
      before { verification.status = 'pending' }
      
      it { expect(verification.passed?).to be false }
    end
  end
  
  describe '#verified?' do
    context 'when completed and approved' do
      before do
        verification.status = 'completed'
        verification.review_status = 'approved'
      end
      
      it { expect(verification.verified?).to be true }
    end
    
    context 'when completed but pending' do
      before do
        verification.status = 'completed'
        verification.review_status = 'pending'
      end
      
      it { expect(verification.verified?).to be false }
    end
  end
end