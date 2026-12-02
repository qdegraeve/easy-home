# Practical information of a household: its managers and members see and change it. A guest sees none for now,
# even one given everything (guest_full_access): the sensitive ones must open one by one, never with the rest
# (decision 5); they open to guests in the PR "Infos et invités".
class HouseholdInfoPolicy < HouseholdRecordPolicy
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
