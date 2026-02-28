require 'rails_helper'

RSpec.describe User, type: :model do
  # ============================================
  # Validations Tests
  # ============================================
  describe 'validations' do
    it { should validate_presence_of(:email) }
    it { should validate_uniqueness_of(:email).case_insensitive }
    
    it { should allow_value('user@example.com').for(:email) }
    it { should_not allow_value('invalid_email').for(:email) }
    
    it { should define_enum_for(:role).with_values(earner: 0, advertiser: 1, admin: 2) }
  end
  
  # ============================================
  # Associations Tests
  # ============================================
  describe 'associations' do
    it { should have_one(:wallet).dependent(:destroy) }
    it { should have_one(:kyc).dependent(:destroy) }
    it { should have_many(:tasks).with_foreign_key(:advertiser_id) }
    it { should have_many(:task_completions).dependent(:destroy) }
    it { should have_many(:notifications).dependent(:destroy) }
  end
  
  # ============================================
  # Instance Methods Tests
  # ============================================
  describe '#full_name' do
    let(:user) { build(:user, first_name: 'John', last_name: 'Doe') }
    
    it 'returns full name' do
      expect(user.full_name).to eq('John Doe')
    end
  end
  
  describe '#verified?' do
    let(:verified_user) { build(:user, verified_at: Time.current) }
    let(:unverified_user) { build(:user, :unverified) }
    
    it 'returns true for verified user' do
      expect(verified_user.verified?).to be true
    end
    
    it 'returns false for unverified user' do
      expect(unverified_user.verified?).to be false
    end
  end
  
  describe '#advertiser?' do
    let(:advertiser) { build(:user, role: 'advertiser') }
    let(:earner) { build(:user, role: 'earner') }
    
    it 'returns true for advertiser' do
      expect(advertiser.advertiser?).to be true
    end
    
    it 'returns false for earner' do
      expect(earner.advertiser?).to be false
    end
  end
  
  describe '#admin?' do
    let(:admin) { build(:user, role: 'admin') }
    let(:earner) { build(:user, role: 'earner') }
    
    it 'returns true for admin' do
      expect(admin.admin?).to be true
    end
    
    it 'returns false for earner' do
      expect(earner.admin?).to be false
    end
  end
  
  # ============================================
  # Factory Tests
  # ============================================
  describe 'factories' do
    it 'has a valid user factory' do
      expect(build(:user)).to be_valid
    end
    
    it 'has a valid admin factory' do
      admin = create(:admin)
      expect(admin).to be_valid
      expect(admin.role).to eq('admin')
    end
  end
end