# The shopping list of a household: its managers and members see it and change it. A guest sees nothing for now; the
# option "Liste de courses" of their access opens it (docs/conception/liste-de-courses.md, § 4).
class ShoppingItemPolicy < HouseholdRecordPolicy
  def index?
    manage?
  end

  def show?
    manage?
  end

  # Check and uncheck, clear the basket and bring it back.
  def check?
    manage?
  end

  # "Ranger chez …": the store of an article, in one tap.
  def place?
    manage?
  end

  def clear?
    manage?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user

      scope.where(household_id: managed_household_ids)
    end
  end
end
