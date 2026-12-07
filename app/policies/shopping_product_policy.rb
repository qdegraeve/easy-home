# The catalogue of a household's shopping list: read with the list, by those who use it (its managers and members, a
# guest given the list). It has no screen: it is never changed directly.
class ShoppingProductPolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    def resolve
      ShoppingItemPolicy::Scope.new(user, scope).resolve
    end
  end
end
