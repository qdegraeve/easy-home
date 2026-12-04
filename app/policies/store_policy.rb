# The stores of a household's shopping list: its managers and members add, rename and delete them. A guest given
# the shopping list (later) uses them without managing them (docs/conception/liste-de-courses.md, § 4).
class StorePolicy < HouseholdRecordPolicy
  def index?
    manage?
  end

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
