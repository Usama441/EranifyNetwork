# Policy for Task authorization
class TaskPolicy < ApplicationPolicy
  # Earners can view available tasks, Admin and Advertiser can also view
  def index?
    user_present? && (earner? || admin? || advertiser?)
  end

  def show?
    user_present? && (earner? || admin? || advertiser_owner?)
  end

  # Earners can complete tasks (not create)
  def create?
    false
  end

  def new?
    false
  end

  # Only admin or task owner (advertiser) can update
  def update?
    admin? || advertiser_owner?
  end

  # Only admin or task owner can destroy
  def destroy?
    admin? || advertiser_owner?
  end

  # Earners can complete tasks
  def complete?
    user_present? && earner? && record.can_be_completed_by?(user)
  end

  private

  def advertiser_owner?
    advertiser? && record.advertiser_id == user.id
  end

  # Scope for tasks
  class Scope < Scope
    def resolve
      case user&.role
      when 'admin'
        scope.all
      when 'advertiser'
        scope.where(advertiser_id: user.id)
      when 'earner'
        scope.active.available
      else
        scope.none
      end
    end
  end
end