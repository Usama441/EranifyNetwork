# Policy for Withdrawal authorization
class WithdrawalPolicy < ApplicationPolicy
  # Only users with approved KYC can view withdrawals
  def index?
    user_present? && user.kyc_approved?
  end

  def show?
    user_present? && (owner? || admin?)
  end

  # Only users with approved KYC and sufficient balance can create withdrawals
  def create?
    user_present? && 
      user.kyc_approved? && 
      user.balance >= SystemSetting.minimum_withdrawal_amount
  end

  def new?
    create?
  end

  # Only admin can update withdrawals (process them)
  def update?
    admin?
  end

  # Only admin can destroy withdrawals
  def destroy?
    admin?
  end

  # Scope for withdrawals - users can only see their own, admin sees all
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