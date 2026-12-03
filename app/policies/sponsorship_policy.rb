# Sponsorships (ADR 0024): the invitations without a place, sent, renewed and cancelled by the admins of the app only.
class SponsorshipPolicy < ApplicationPolicy
  def index?
    user&.admin? || false
  end

  def create?
    index?
  end

  # A link not used yet.
  def renew?
    index? && record.sponsorship? && record.accepted_at.nil?
  end

  def destroy?
    renew?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      user&.admin? ? scope.sponsorships : scope.none
    end
  end
end
