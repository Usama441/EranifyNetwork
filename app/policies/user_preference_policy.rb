# Policy for UserPreference authorization
class UserPreferencePolicy < ApplicationPolicy
  # Users can view their own preferences
  def show?
    user_present? && owner?
  end

  # Users can update their own preferences
  def update?
    user_present? && owner?
  end

  private

  def owner?
    record.user_id == user.id
  end

  # Scope for preferences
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