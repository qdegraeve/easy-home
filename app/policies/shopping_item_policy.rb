# The shopping list of a household (docs/conception/liste-de-courses.md, § 4): its managers and members use it, and a
# guest given "Liste de courses" during their period: they see it, add, check, change, place and clear the articles.
# The stores are managed by the members only (StorePolicy).
class ShoppingItemPolicy < HouseholdRecordPolicy
  def index?
    use?
  end

  def show?
    use?
  end

  def create?
    use?
  end

  def new?
    use?
  end

  def update?
    use?
  end

  def edit?
    use?
  end

  def destroy?
    use?
  end

  # Check and uncheck, clear the basket and bring it back.
  def check?
    use?
  end

  # "Où l'acheter ?": the store of an article, in one tap.
  def place?
    use?
  end

  def clear?
    use?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user

      scope.where(household_id: managed_household_ids)
        .or(scope.where(household_id: GuestVisibilityQuery.new(user).shopping_household_ids))
    end
  end

  private

  def use?
    manage? || GuestVisibilityQuery.new(user).shopping_household_ids.exists?(household_id: record.household_id)
  end
end
