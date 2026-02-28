require 'rails_helper'

RSpec.describe Platform, type: :model do
  # ============================================
  # Validations Tests
  # ============================================
  describe 'validations' do
    subject { create(:platform) }
    
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:display_name) }
    it { should validate_uniqueness_of(:name) }
    it { should validate_uniqueness_of(:display_name) }
  end
  
  # ============================================
  # Associations Tests
  # ============================================
  describe 'associations' do
    it { should have_many(:task_actions).dependent(:destroy) }
  end
  
  # ============================================
  # Scopes Tests
  # ============================================
  describe 'scopes' do
    describe '.active' do
      let!(:active_platform) { create(:platform, active: true) }
      let!(:inactive_platform) { create(:platform, :inactive) }
      
      it 'returns only active platforms' do
        expect(Platform.active).to include(active_platform)
        expect(Platform.active).not_to include(inactive_platform)
      end
    end
    
    describe '.ordered' do
      it 'returns platforms ordered by sort_order' do
        platform1 = create(:platform, sort_order: 2)
        platform2 = create(:platform, sort_order: 1)
        
        result = Platform.ordered
        expect(result.index(platform2)).to be < result.index(platform1)
      end
    end
  end
  
  # ============================================
  # Instance Methods Tests
  # ============================================
  describe '#available_actions' do
    let(:platform) { create(:platform) }
    let!(:task_action) { create(:task_action, platform: platform, active: true) }
    let!(:inactive_action) { create(:task_action, :inactive, platform: platform) }
    
    it 'returns only active task actions' do
      expect(platform.available_actions).to include(task_action)
      expect(platform.available_actions).not_to include(inactive_action)
    end
  end
  
  # ============================================
  # Factory Tests
  # ============================================
  describe 'factories' do
    it 'has a valid platform factory' do
      expect(build(:platform)).to be_valid
    end
    
    it 'has a valid instagram_platform factory' do
      platform = create(:instagram_platform)
      expect(platform).to be_valid
      expect(platform.name).to eq('instagram')
    end
    
    it 'has a valid youtube_platform factory' do
      platform = create(:youtube_platform)
      expect(platform).to be_valid
      expect(platform.name).to eq('youtube')
    end
  end
end