# The useful addresses of a household (ADR 0029): its managers and members see and change them. A guest sees none for
# now, even one given everything.
class ContactPolicy < HouseholdRecordPolicy
  def show?
    manage?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user

      scope.where(household_id: managed_household_ids)
    end
  end
end
