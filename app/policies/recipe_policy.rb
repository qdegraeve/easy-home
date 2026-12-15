# The recipes of a household (ADR 0031): its managers and members see, add and change them; a guest sees none. Deleting
# one takes the notes and opinions of the others with it: only who added it, or a manager of the household.
class RecipePolicy < HouseholdRecordPolicy
  def show?
    manage?
  end

  # Each member gives their opinion and notes "faite" (ADR 0031); not a guest.
  def rate?
    manage?
  end

  def cook?
    manage?
  end

  def destroy?
    return false unless manage?

    record.created_by_id == user.id || HouseholdPolicy.new(user, record.household).update?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user

      scope.where(household_id: managed_household_ids)
    end
  end
end
