# Policy for KYC authorization
class KycPolicy < ApplicationPolicy
  # Users can view their own KYC
  def show?
    user_present? && (owner? || admin?)
  end

  # Users can create KYC submissions if they don't have an approved KYC
  def create?
    user_present? && !user.kyc_approved?
  end

  def new?
    create?
  end

  # Users can update their own KYC if not approved
  def update?
    user_present? && owner? && !record.approved?
  end

  def edit?
    update?
  end

  # Only admin can destroy KYC records
  def destroy?
    admin?
  end

  # Admin can approve/reject
  def approve?
    admin?
  end

  def reject?
    admin?
  end

  private

  def owner?
    record.user_id == user.id
  end

  # Scope for KYC records
  class Scope < Scope
    def resolve
      if user.admin?
        scope.all
      else
        scope.where(user: user)
      end
    end
  end
end