class Kyc < ApplicationRecord
  # ========== ASSOCIATIONS ==========
  belongs_to :user
  belongs_to :reviewed_by, class_name: 'User', optional: true
  
  # ActiveStorage Attachments
  has_one_attached :cnic_front
  has_one_attached :cnic_back
  has_one_attached :selfie_with_cnic
  
  # ========== ENUMS ==========
  enum :status, {
    not_submitted: 'not_submitted',
    pending_review: 'pending_review',
    approved: 'approved',
    rejected: 'rejected'
  }, default: :not_submitted
  
  enum :payment_method, {
    jazzcash: 'jazzcash',
    easypaisa: 'easypaisa',
    bank: 'bank'
  }, default: :jazzcash
  
  # ========== VALIDATIONS ==========
  # Identity validations
  validates :full_name, presence: { message: 'Full name is required' },
            length: { minimum: 3, maximum: 100 }
  validates :father_name, presence: { message: "Father's name is required" },
            length: { minimum: 3, maximum: 100 }
  validates :cnic_number, presence: { message: 'CNIC number is required' },
            uniqueness: { message: 'This CNIC is already registered' },
            format: { with: /\A\d{5}-?\d{7}-?\d{1}\z/, message: 'Invalid CNIC format (XXXXX-XXXXXXX-X)' }
  validates :date_of_birth, presence: { message: 'Date of birth is required' }
  validate :age_must_be_at_least_18
  validate :date_of_birth_cannot_be_in_future
  
  # Mobile number validation
  validates :mobile_number, presence: { message: 'Mobile number is required' },
            format: { with: /\A(\+92|0)?3\d{9}\z/, message: 'Invalid Pakistani mobile number' }
  
  # Address validations
  validates :address, presence: { message: 'Address is required' },
            length: { minimum: 10, maximum: 500 }
  validates :city, presence: { message: 'City is required' }
  validates :province, presence: { message: 'Province is required' }
  validates :country, presence: { message: 'Country is required' }
  
  # Payment method validations
  validates :account_title, presence: { message: 'Account title is required' }
  validates :account_number, presence: { message: 'Account number is required' }
  validates :iban, presence: { message: 'IBAN is required for bank transfer' }, if: :bank?
  
  # Image validations - validate when submitting for review
  validates :cnic_front, presence: { message: 'CNIC front image is required' }, on: :submit_for_review
  validates :cnic_back, presence: { message: 'CNIC back image is required' }, on: :submit_for_review
  validates :selfie_with_cnic, presence: { message: 'Selfie with CNIC is required' }, on: :submit_for_review
  
  validate :validate_image_types, if: -> { cnic_front.attached? || cnic_back.attached? || selfie_with_cnic.attached? }
  validate :validate_image_sizes, if: -> { cnic_front.attached? || cnic_back.attached? || selfie_with_cnic.attached? }
  
  # ========== SCOPES ==========
  scope :pending, -> { where(status: 'pending_review') }
  scope :approved, -> { where(status: 'approved') }
  scope :rejected, -> { where(status: 'rejected') }
  scope :expired, -> { where('expires_at < ?', Time.current) }
  
  # ========== CALLBACKS ==========
  before_save :format_cnic_number
  before_save :format_mobile_number
  
  # ========== INSTANCE METHODS ==========
  
  # Submit KYC for review
  def submit_for_review!
    return false unless valid?(:submit_for_review)
    
    update!(
      status: 'pending_review',
      submitted_at: Time.current
    )
  end
  
  # Approve KYC
  def approve!(admin, notes: nil)
    update!(
      status: 'approved',
      reviewed_by: admin,
      reviewed_at: Time.current,
      admin_notes: notes,
      expires_at: 5.years.from_now,
      rejection_reason: nil
    )
  end
  
  # Reject KYC
  def reject!(admin, reason:, notes: nil)
    update!(
      status: 'rejected',
      reviewed_by: admin,
      reviewed_at: Time.current,
      rejection_reason: reason,
      admin_notes: notes
    )
  end
  
  # Check if KYC is approved
  def approved?
    status == 'approved' && !expired?
  end
  
  # Check if expired
  def expired?
    expires_at.present? && expires_at < Time.current
  end
  
  # Status badge for display
  def status_badge
    case status
    when 'not_submitted'
      { class: 'badge-secondary', text: 'Not Submitted', color: '#6b7280' }
    when 'pending_review'
      { class: 'badge-warning', text: 'Pending Review', color: '#f59e0b' }
    when 'approved'
      { class: 'badge-success', text: 'Approved', color: '#10b981' }
    when 'rejected'
      { class: 'badge-danger', text: 'Rejected', color: '#ef4444' }
    end
  end
  
  # Formatted CNIC for display
  def formatted_cnic
    cnic_number.gsub(/(\d{5})(\d{7})(\d{1})/, '\1-\2-\3')
  end
  
  # Formatted mobile for display
  def formatted_mobile
    mobile_number.start_with?('+92') ? mobile_number : "+92#{mobile_number.last(10)}"
  end
  
  # Days until expiry
  def days_until_expiry
    return nil unless expires_at
    [(expires_at.to_date - Date.current).to_i, 0].max
  end
  
  # Completion percentage
  def completion_percentage
    fields = [full_name, father_name, cnic_number, date_of_birth, mobile_number,
              address, city, province, payment_method, account_title, account_number]
    filled = fields.count(&:present?)
    images = [cnic_front.attached?, cnic_back.attached?, selfie_with_cnic.attached?]
    filled_images = images.count(true)
    
    total = fields.size + 3 # 3 images
    completed = filled + filled_images
    
    ((completed.to_f / total) * 100).round
  end
  
  # ========== CLASS METHODS ==========
  
  # Provinces list for Pakistan
  def self.provinces
    %w[Punjab Sindh Khyber\ Pakhtunkhwa Balochistan Islamabad Gilgit-Baltistan Azad\ Kashmir]
  end
  
  # Payment methods list
  def self.payment_methods_list
    {
      'jazzcash' => 'JazzCash',
      'easypaisa' => 'Easypaisa',
      'bank' => 'Bank Account'
    }
  end
  
  private
  
  def format_cnic_number
    self.cnic_number = cnic_number.gsub(/[^0-9]/, '')
  end
  
  def format_mobile_number
    # Remove spaces and dashes
    self.mobile_number = mobile_number.gsub(/[\s\-]/, '')
    # Convert 03XX to +923XX
    if mobile_number.start_with?('0')
      self.mobile_number = '+92' + mobile_number[1..]
    elsif !mobile_number.start_with?('+92')
      self.mobile_number = '+92' + mobile_number
    end
  end
  
  def age_must_be_at_least_18
    return unless date_of_birth.present?
    
    age = ((Time.current.to_date - date_of_birth).to_i / 365.25).floor
    if age < 18
      errors.add(:date_of_birth, 'You must be at least 18 years old')
    end
  end
  
  def date_of_birth_cannot_be_in_future
    return unless date_of_birth.present?
    
    if date_of_birth > Date.current
      errors.add(:date_of_birth, 'cannot be in the future')
    end
  end
  
  def validate_image_types
    allowed_types = ['image/jpeg', 'image/png', 'image/jpg']
    
    [cnic_front, cnic_back, selfie_with_cnic].each do |image|
      next unless image.attached?
      
      unless allowed_types.include?(image.content_type)
        errors.add(:base, 'Images must be JPEG or PNG format')
      end
    end
  end
  
  def validate_image_sizes
    max_size = 5.megabytes
    
    [cnic_front, cnic_back, selfie_with_cnic].each do |image|
      next unless image.attached?
      
      if image.byte_size > max_size
        errors.add(:base, 'Each image must be less than 5MB')
      end
    end
  end
end