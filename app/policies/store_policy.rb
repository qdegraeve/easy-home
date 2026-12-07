# The stores of a household's shopping list: its managers and members add, rename and delete them. A guest given
# the shopping list uses them (the chips, "Où l'acheter ?") without managing them (docs/conception/liste-de-courses.md,
# § 4): the scope lets them read the stores, every action stays the members'.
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

      ShoppingItemPolicy::Scope.new(user, scope).resolve
    end
  end
end
