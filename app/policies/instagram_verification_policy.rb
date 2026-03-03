# frozen_string_literal: true

# Policy for Instagram verification access control
class InstagramVerificationPolicy < ApplicationPolicy
  # Only advertisers and admins can review verifications
  def index?
    user&.advertiser? || user&.admin?
  end

  def show?
    user&.advertiser? && record_belongs_to_advertiser?
  end

  def approve?
    user&.advertiser? && record_belongs_to_advertiser?
  end

  def reject?
    user&.advertiser? && record_belongs_to_advertiser?
  end

  # Scope for advertiser's verifications
  class Scope < Scope
    def resolve
      if user&.advertiser?
        scope.joins(task_completion: :task)
             .where(tasks: { advertiser_id: user.id })
      else
        scope.none
      end
    end
  end

  private

  def record_belongs_to_advertiser?
    record.task_completion&.task&.advertiser_id == user.id
  end
end