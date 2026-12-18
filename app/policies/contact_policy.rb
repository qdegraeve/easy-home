# The useful addresses of a household (ADR 0029): its managers and members see and change them. A guest sees none for
# now, even one given everything.
class ContactPolicy < HouseholdRecordPolicy
  # The section Adresses: shown as soon as the user is a member or manager of one household, whichever household is
  # active (ADR 0033). Asked on the class: `policy(Contact).index?`.
  def index?
    return false unless user

    Scope.new(user, Contact).households.exists?
  end

  def show?
    manage?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user

      scope.where(household_id: managed_household_ids)
    end

    # The address books of the user: the households whose addresses they see (the community, for the addresses).
    def households
      Household.where(id: managed_household_ids)
    end
  end
end
