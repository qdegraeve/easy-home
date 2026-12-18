# The recipes of a household (ADR 0031): its managers and members see, add and change them; a guest sees none, unless
# its kitchen is opened to them (guest_kitchen_access, during their period): they see the recipes, and, but for a read
# only guest (ADR 0024), give their opinion and note "faite", never add nor change one. Deleting one takes the notes
# and opinions of the others with it: only who added it, or a manager of the household.
class RecipePolicy < HouseholdRecordPolicy
  # The section Cuisine: shown as soon as one household of the community has its kitchen open to the user, whichever
  # household is active (ADR 0033). Asked on the class: `policy(Recipe).index?`.
  def index?
    return false unless user

    Scope.new(user, Recipe).households.exists?
  end

  def show?
    manage? || kitchen_opened?
  end

  # Each member gives their opinion and notes "faite" (ADR 0031), and a guest given the kitchen, unless read only.
  def rate?
    manage? || (kitchen_opened? && HouseholdPolicy.new(user, record.household).do_tasks?)
  end

  def cook?
    rate?
  end

  def destroy?
    return false unless manage?

    record.created_by_id == user.id || HouseholdPolicy.new(user, record.household).update?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user

      scope.where(household_id: kitchen_household_ids)
    end

    # The kitchens of the user: the households whose recipes they see (the community, for the recipes).
    def households
      Household.where(id: kitchen_household_ids)
    end

    private

    def kitchen_household_ids
      Household.where(id: managed_household_ids)
        .or(Household.where(id: GuestVisibilityQuery.new(user).kitchen_household_ids))
        .select(:id)
    end
  end

  private

  def kitchen_opened?
    return false unless user
    return @kitchen_opened if defined?(@kitchen_opened)

    @kitchen_opened = GuestVisibilityQuery.new(user).kitchen_household_ids.exists?(household_id: record.household_id)
  end
end
