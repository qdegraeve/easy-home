module Recipes
  # "Ajouter aux courses" on the sheet of a recipe (docs/conception/cuisine.md, § 5), and the "Annuler" of its toast.
  # The toast shows on the list of recipes: the form leaves the dialog, as any action that does not stay in it.
  class ShoppingAdditionsController < ApplicationController
    def create
      recipe = find_recipe
      authorize ShoppingItem.new(household: recipe.household), :create?
      servings = recipe.servings_from(params[:servings])
      result = Recipes::AddToShopping.new.call(
        household: recipe.household,
        user: Current.user,
        recipe:,
        servings:,
        ingredient_indexes: ingredient_indexes(recipe)
      )

      if result.success?
        outcome = result.value!
        flash[:notice] = message(outcome)
        if outcome.added.any?
          flash[:undo_recipe_addition] = { recipe_id: recipe.id, item_ids: outcome.added.map(&:id) }
        end
        redirect_to recipes_path, status: :see_other
      else
        redirect_to recipe_path(recipe, servings:), alert: t(".nothing_selected"), status: :see_other
      end
    end

    def destroy
      recipe = find_recipe
      authorize ShoppingItem.new(household: recipe.household), :destroy?
      result = Recipes::RemoveFromShopping.new.call(
        household: recipe.household,
        ids: params.permit(item_ids: [])[:item_ids]
      )

      redirect_to recipes_path, notice: t(".success", count: result.value!), status: :see_other
    end

    private

    def find_recipe
      policy_scope(Recipe).find(params[:recipe_id]).tap { |recipe| authorize recipe, :show? }
    end

    # "Tout ajouter" (the button named all) sends every line; otherwise the boxes ticked.
    def ingredient_indexes(recipe)
      return (0...recipe.ingredient_lines.size).to_a if params[:all].present?

      params.permit(ingredient_indexes: [])[:ingredient_indexes].to_a.filter_map do |index|
        Integer(index, 10, exception: false)
      end
    end

    # "3 ingrédients dans les courses. Déjà dans les courses : riz, tomates."
    def message(outcome)
      [
        (t(".added", count: outcome.added.size) if outcome.added.any?),
        (t(".already", names: outcome.already.join(", ")) if outcome.already.any?),
        (t(".refused", names: outcome.refused.join(", ")) if outcome.refused.any?)
      ].compact.join(" ")
    end
  end
end
