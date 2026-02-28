require 'rails_helper'

RSpec.describe Task, type: :model do
  # ============================================
  # Validations Tests
  # ============================================
  describe 'validations' do
    it { should validate_presence_of(:title) }
    it { should validate_numericality_of(:reward_points).is_greater_than(0) }
  end
  
  # ============================================
  # Associations Tests
  # ============================================
  describe 'associations' do
    it { should belong_to(:advertiser).class_name('User').optional }
    it { should have_many(:task_completions).dependent(:destroy) }
  end
  
  # ============================================
  # Factory Tests
  # ============================================
  describe 'factories' do
    it 'has a valid task factory' do
      expect(build(:task)).to be_valid
    end
    
    it 'creates task with advertiser' do
      task = create(:task)
      expect(task.advertiser).to be_present
      expect(task.advertiser.role).to eq('advertiser')
    end
  end
end