module Recipes
  # "On l'a faite aujourd'hui" on the sheet of a recipe (ADR 0031): today, in the time zone of the household, for the
  # member who taps. The same member twice the same day adds nothing (unique index). The panel of the Notes tab and
  # the "Faite le" line of the head are replaced in place (RecipeNotesResponse).
  class CookingsController < ApplicationController
    include RecipeNotesResponse

    def create
      recipe = policy_scope(Recipe).find(params[:recipe_id])
      authorize recipe, :cook?
      recipe.cookings.create_or_find_by!(cooked_by: Current.user, cooked_on: Time.zone.today)

      answer_in_recipe_sheet(recipe, message: t(".success"))
    end
  end
end
