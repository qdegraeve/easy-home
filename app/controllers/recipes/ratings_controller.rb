module Recipes
  # "Ton avis" on the sheet of a recipe (ADR 0031): one opinion per member, given or changed with a tap. The panel of
  # the Notes tab is replaced in place (RecipeNotesResponse).
  class RatingsController < ApplicationController
    include RecipeNotesResponse

    def update
      recipe = policy_scope(Recipe).find(params[:recipe_id])
      authorize recipe, :rate?
      value = value_param
      unless RecipeRating::VALUES.key?(value)
        return answer_in_recipe_sheet(recipe, message: t(".invalid"), tone: :alert)
      end

      rating = recipe.ratings.create_or_find_by!(user: Current.user) { |new_rating| new_rating.value = value }
      rating.update!(value:)
      answer_in_recipe_sheet(recipe, message: t(".success"))
    end

    private

    # Anything that is not a whole number is no opinion: refused.
    def value_param
      Integer(params[:value].to_s, 10, exception: false)
    end
  end
end
