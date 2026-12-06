# The catalogue of a household's shopping list: read with the list, by those who use it (its managers and members
# for now; a guest given the list, later). It has no screen: it is never changed directly.
class ShoppingProductPolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user

      scope.where(household_id: managed_household_ids)
    end
  end
end
