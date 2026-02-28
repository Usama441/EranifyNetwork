# Base policy class for all Pundit policies
class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  def index?
    false
  end

  def show?
    false
  end

  def create?
    false
  end

  def new?
    create?
  end

  def update?
    false
  end

  def edit?
    update?
  end

  def destroy?
    false
  end

  private

  # Helper methods for policies
  def user_present?
    user.present?
  end

  def owner?
    record.respond_to?(:user) && record.user == user
  end

  def admin?
    user&.admin?
  end

  def earner?
    user&.earner?
  end

  def advertiser?
    user&.advertiser?
  end

  class Scope
    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      raise NotImplementedError, "You must define #resolve in #{self.class}"
    end

    private

    attr_reader :user, :scope
  end
end