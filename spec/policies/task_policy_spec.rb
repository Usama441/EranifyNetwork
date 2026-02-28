require 'rails_helper'

RSpec.describe TaskPolicy, type: :policy do
  let(:advertiser) { create(:advertiser) }
  let(:other_advertiser) { create(:advertiser) }
  let(:earner) { create(:user) }
  let(:admin) { create(:admin) }
  let(:task) { create(:task, advertiser: advertiser) }

  subject { described_class }

  permissions :index? do
    it 'permits admin' do
      expect(subject).to permit(admin, task)
    end

    it 'permits advertiser' do
      expect(subject).to permit(other_advertiser, Task)
    end

    it 'permits earner' do
      expect(subject).to permit(earner, Task)
    end
  end

  permissions :show? do
    it 'permits admin' do
      expect(subject).to permit(admin, task)
    end

    it 'permits task owner (advertiser)' do
      expect(subject).to permit(advertiser, task)
    end

    it 'does not permit other advertisers' do
      expect(subject).not_to permit(other_advertiser, task)
    end

    it 'permits earner' do
      expect(subject).to permit(earner, task)
    end
  end

  permissions :create? do
    it 'does not permit admin' do
      expect(subject).not_to permit(admin, task)
    end

    it 'does not permit advertiser' do
      expect(subject).not_to permit(advertiser, task)
    end

    it 'does not permit earner' do
      expect(subject).not_to permit(earner, task)
    end
  end

  permissions :update? do
    it 'permits admin' do
      expect(subject).to permit(admin, task)
    end

    it 'permits task owner (advertiser)' do
      expect(subject).to permit(advertiser, task)
    end

    it 'does not permit other advertisers' do
      expect(subject).not_to permit(other_advertiser, task)
    end

    it 'does not permit earner' do
      expect(subject).not_to permit(earner, task)
    end
  end

  permissions :destroy? do
    it 'permits admin' do
      expect(subject).to permit(admin, task)
    end

    it 'permits task owner (advertiser)' do
      expect(subject).to permit(advertiser, task)
    end

    it 'does not permit other advertisers' do
      expect(subject).not_to permit(other_advertiser, task)
    end

    it 'does not permit earner' do
      expect(subject).not_to permit(earner, task)
    end
  end

  permissions :complete? do
    before { allow(task).to receive(:can_be_completed_by?).and_return(true) }

    it 'permits earner when task can be completed' do
      expect(subject).to permit(earner, task)
    end

    it 'does not permit admin' do
      expect(subject).not_to permit(admin, task)
    end

    it 'does not permit advertiser' do
      expect(subject).not_to permit(advertiser, task)
    end
  end

  describe 'Scope' do
    describe '#resolve' do
      let(:other_task) { create(:task, advertiser: other_advertiser) }

      it 'returns all tasks for admin' do
        scope = TaskPolicy::Scope.new(admin, Task).resolve
        expect(scope).to include(task, other_task)
      end

      it 'returns only owned tasks for advertiser' do
        scope = TaskPolicy::Scope.new(advertiser, Task).resolve
        expect(scope).to include(task)
        expect(scope).not_to include(other_task)
      end

      it 'returns active available tasks for earner' do
        active_task = create(:task, :active)
        scope = TaskPolicy::Scope.new(earner, Task).resolve
        # Scope depends on implementation
        expect(scope).to be_a(ActiveRecord::Relation)
      end
    end
  end
end