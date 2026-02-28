require 'rails_helper'

RSpec.describe TaskAction, type: :model do
  # ============================================
  # Validations Tests
  # ============================================
  describe 'validations' do
    it { should validate_presence_of(:action) }
    it { should validate_presence_of(:display_name) }
    it { should validate_numericality_of(:default_points).is_greater_than(0) }
  end
  
  # ============================================
  # Associations Tests
  # ============================================
  describe 'associations' do
    it { should belong_to(:platform) }
  end
  
  # ============================================
  # Uniqueness Tests
  # ============================================
  describe 'uniqueness' do
    let(:platform) { create(:platform) }
    
    it 'requires unique action per platform' do
      create(:task_action, platform: platform, action: 'follow')
      duplicate = build(:task_action, platform: platform, action: 'follow')
      
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:action]).to include('has already been taken')
    end
  end
  
  # ============================================
  # Scopes Tests
  # ============================================
  describe 'scopes' do
    describe '.active' do
      let(:platform) { create(:platform) }
      let!(:active_action) { create(:task_action, platform: platform, active: true) }
      let!(:inactive_action) { create(:task_action, :inactive, platform: platform) }
      
      it 'returns only active task actions' do
        expect(TaskAction.active).to include(active_action)
        expect(TaskAction.active).not_to include(inactive_action)
      end
    end
    
    describe '.ordered' do
      it 'returns actions ordered by sort_order' do
        platform = create(:platform)
        action1 = create(:task_action, platform: platform, sort_order: 2)
        action2 = create(:task_action, platform: platform, sort_order: 1)
        
        result = TaskAction.ordered
        expect(result.index(action2)).to be < result.index(action1)
      end
    end
  end
  
  # ============================================
  # Factory Tests
  # ============================================
  describe 'factories' do
    it 'has a valid task_action factory' do
      expect(build(:task_action)).to be_valid
    end
    
    it 'has a valid follow trait' do
      task_action = create(:task_action, :follow)
      expect(task_action.action).to eq('follow')
      expect(task_action.default_points).to eq(5)
    end
  end
end