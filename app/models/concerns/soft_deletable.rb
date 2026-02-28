module SoftDeletable
  extend ActiveSupport::Concern
  
  included do
    scope :active, -> { where(deleted_at: nil) }
    scope :deleted, -> { where.not(deleted_at: nil) }
    scope :activated, -> { where(deactivated_at: nil) }
    scope :deactivated, -> { where.not(deactivated_at: nil) }
  end
  
  # Soft delete the record
  def soft_delete!
    update!(deleted_at: Time.current)
  end
  
  # Restore a soft deleted record
  def restore!
    update!(deleted_at: nil)
  end
  
  # Deactivate account (temporary)
  def deactivate!
    update!(deactivated_at: Time.current)
  end
  
  # Activate account
  def activate!
    update!(deactivated_at: nil)
  end
  
  # Check if record is deleted
  def deleted?
    deleted_at.present?
  end
  
  # Check if record is deactivated
  def deactivated?
    deactivated_at.present?
  end
  
  # Check if account is active (not deleted and not deactivated)
  def account_active?
    !deleted? && !deactivated?
  end
end