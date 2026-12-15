module Recipes
  # The cooking mode of a recipe (ADR 0031, docs/conception/cuisine.md, § 6): a full-screen page, one step at a time,
  # for the number of people chosen on the sheet. Everything in it happens in the page (Stimulus), nothing is saved on
  # the way; "Terminé", on the last step, notes the recipe cooked today for the member and goes back to the list.
  class CookingModesController < ApplicationController
    def show
      @recipe = policy_scope(Recipe).find(params[:recipe_id])
      authorize @recipe
      @servings = @recipe.servings_from(params[:servings])
      @steps = @recipe.step_lines
      return if @steps.any?

      redirect_to(recipe_path(@recipe, tab: "steps", servings: @servings), alert: t(".no_steps"))
    end

    def create
      recipe = policy_scope(Recipe).find(params[:recipe_id])
      authorize recipe, :cook?
      recipe.mark_cooked_by!(Current.user)

      redirect_to(recipes_path, notice: t(".success", name: recipe.name), status: :see_other)
    end
  end
end
