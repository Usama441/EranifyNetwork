# frozen_string_literal: true

require 'rails_helper'

RSpec.describe InstagramVerificationPolicy, type: :policy do
  let(:advertiser) { create(:user, :advertiser) }
  let(:other_advertiser) { create(:user, :advertiser) }
  let(:earner) { create(:user, :earner) }
  let(:admin) { create(:user, :admin) }
  let(:task) { create(:task, advertiser: advertiser) }
  let(:other_task) { create(:task, advertiser: other_advertiser) }
  let(:task_completion) { create(:task_completion, task: task, user: earner, status: 'pending') }
  let(:other_task_completion) { create(:task_completion, task: other_task, user: earner, status: 'pending') }
  let(:verification) { create(:instagram_verification, task_completion: task_completion, review_status: 'pending') }
  let(:other_verification) { create(:instagram_verification, task_completion: other_task_completion, review_status: 'pending') }
  
  subject { described_class }
  
  permissions :index? do
    it 'grants access to advertisers' do
      expect(subject).to permit(advertiser, InstagramVerification)
    end
    
    it 'denies access to earners' do
      expect(subject).not_to permit(earner, InstagramVerification)
    end
    
    it 'grants access to admins' do
      expect(subject).to permit(admin, InstagramVerification)
    end
    
    it 'denies access to unauthenticated users' do
      expect(subject).not_to permit(nil, InstagramVerification)
    end
  end
  
  permissions :show? do
    context 'when user owns the task' do
      it 'grants access' do
        expect(subject).to permit(advertiser, verification)
      end
    end
    
    context 'when user does not own the task' do
      it 'denies access' do
        expect(subject).not_to permit(other_advertiser, verification)
      end
    end
    
    context 'when user is an earner' do
      it 'denies access' do
        expect(subject).not_to permit(earner, verification)
      end
    end
    
    context 'when user is an admin' do
      it 'denies access (admin is not advertiser)' do
        expect(subject).not_to permit(admin, verification)
      end
    end
    
    context 'when user is not authenticated' do
      it 'denies access' do
        expect(subject).not_to permit(nil, verification)
      end
    end
  end
  
  permissions :approve? do
    context 'when verification is pending review' do
      context 'when user owns the task' do
        it 'grants access' do
          expect(subject).to permit(advertiser, verification)
        end
      end
      
      context 'when user does not own the task' do
        it 'denies access' do
          expect(subject).not_to permit(other_advertiser, verification)
        end
      end
    end
    
    context 'when verification is not pending review' do
      before { verification.update!(review_status: 'approved') }
      
      it 'grants access (service handles status check)' do
        # Policy allows action, service layer handles the pending status check
        expect(subject).to permit(advertiser, verification)
      end
    end
    
    context 'when verification is rejected' do
      before { verification.update!(review_status: 'rejected') }
      
      it 'grants access (service handles status check)' do
        # Policy allows action, service layer handles the pending status check
        expect(subject).to permit(advertiser, verification)
      end
    end
    
    context 'when user is an earner' do
      it 'denies access' do
        expect(subject).not_to permit(earner, verification)
      end
    end
    
    context 'when user is not authenticated' do
      it 'denies access' do
        expect(subject).not_to permit(nil, verification)
      end
    end
  end
  
  permissions :reject? do
    context 'when verification is pending review' do
      context 'when user owns the task' do
        it 'grants access' do
          expect(subject).to permit(advertiser, verification)
        end
      end
      
      context 'when user does not own the task' do
        it 'denies access' do
          expect(subject).not_to permit(other_advertiser, verification)
        end
      end
    end
    
    context 'when verification is not pending review' do
      before { verification.update!(review_status: 'rejected') }
      
      it 'grants access (service handles status check)' do
        # Policy allows action, service layer handles the pending status check
        expect(subject).to permit(advertiser, verification)
      end
    end
    
    context 'when verification is already approved' do
      before { verification.update!(review_status: 'approved') }
      
      it 'grants access (service handles status check)' do
        # Policy allows action, service layer handles the pending status check
        expect(subject).to permit(advertiser, verification)
      end
    end
    
    context 'when user is an earner' do
      it 'denies access' do
        expect(subject).not_to permit(earner, verification)
      end
    end
    
    context 'when user is not authenticated' do
      it 'denies access' do
        expect(subject).not_to permit(nil, verification)
      end
    end
  end
  
  describe 'Scope' do
    let!(:own_verification) { create(:instagram_verification, task_completion: task_completion, review_status: 'pending') }
    let!(:other_verification_record) { create(:instagram_verification, task_completion: other_task_completion, review_status: 'pending') }
    
    subject(:scope) { described_class::Scope.new(user, InstagramVerification).resolve }
    
    context 'as an advertiser' do
      let(:user) { advertiser }
      
      it 'returns only verifications for own tasks' do
        expect(scope).to include(own_verification)
        expect(scope).not_to include(other_verification_record)
      end
    end
    
    context 'as another advertiser' do
      let(:user) { other_advertiser }
      
      it 'returns only verifications for own tasks' do
        expect(scope).to include(other_verification_record)
        expect(scope).not_to include(own_verification)
      end
    end
    
    context 'as an earner' do
      let(:user) { earner }
      
      it 'returns empty relation' do
        expect(scope).to be_empty
      end
    end
    
    context 'as nil user' do
      let(:user) { nil }
      
      it 'returns empty relation' do
        expect(scope).to be_empty
      end
    end
  end
  
  describe '#record_belongs_to_advertiser?' do
    subject(:policy) { described_class.new(advertiser, verification) }
    
    context 'when task belongs to advertiser' do
      it 'returns true' do
        expect(policy.send(:record_belongs_to_advertiser?)).to be true
      end
    end
    
    context 'when task does not belong to advertiser' do
      let(:policy) { described_class.new(other_advertiser, verification) }
      
      it 'returns false' do
        expect(policy.send(:record_belongs_to_advertiser?)).to be false
      end
    end
    
    context 'when task_completion is nil' do
      let(:verification_without_completion) { build(:instagram_verification, task_completion: nil) }
      let(:policy) { described_class.new(advertiser, verification_without_completion) }
      
      it 'returns false' do
        expect(policy.send(:record_belongs_to_advertiser?)).to be false
      end
    end
    
    context 'when task is nil' do
      before { allow(task_completion).to receive(:task).and_return(nil) }
      
      it 'returns false' do
        expect(policy.send(:record_belongs_to_advertiser?)).to be false
      end
    end
  end
end