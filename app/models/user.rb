class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # Enum for roles
  enum :role, { earner: 0, advertiser: 1, admin: 2 }, default: :earner

  # Validations
  validates :first_name, presence: { message: "First name is required" }
  validates :last_name, presence: { message: "Last name is required" }
  validates :phone, presence: { message: "Phone number is required" },
                    format: { with: /\A[\d\s\-\+\(\)]+\z/, message: "Please enter a valid phone number" },
                    length: { minimum: 10, maximum: 15, message: "Phone number must be between 10-15 digits" }

  # Custom validation to prevent duplicate email registration
  validate :check_email_uniqueness_on_create, on: :create

  # Check if user is verified
  def verified?
    verified_at.present?
  end

  # Balance method - placeholder for wallet balance
  def balance
    0 # Will be implemented with wallet system
  end

  private

  def check_email_uniqueness_on_create
    # Devise already handles this, but we want a custom message
    if User.where(email: email).exists?
      errors.add(:email, "is already registered. Please sign in or use a different email.")
    end
  end
end
