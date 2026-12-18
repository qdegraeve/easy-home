# The household of a new recipe (ADR 0033, docs/conception/plusieurs-foyers.md, § 4): the active household if the user
# may add a recipe there, else the first one (by name) where they may; a "Foyer" choice in the form only when there are
# several. The household sent is read again among the households of the user (404 if it is none of them), and the
# recipe built in it goes through `authorize recipe, :create?` (403 for a guest of that household).
module RecipeHouseholdChoice
  private

  # The households where the user may add a recipe, by name.
  def recipe_households
    policy_scope(Household).order(:name, :id).select { |household| policy(Recipe.new(household:)).create? }
  end

  # `chosen_id`: what the form sent, if anything. Without any household where the user may add a recipe, the active one
  # is returned: the policy then answers for it.
  def household_for_new_recipe(chosen_id)
    return policy_scope(Household).find(chosen_id.to_s) if chosen_id.present?

    choices = recipe_households
    choices.find { |household| household.id == current_household.id } || choices.first || current_household
  end
end
