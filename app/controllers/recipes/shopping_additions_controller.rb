module Recipes
  # "Ajouter aux courses" on the sheet of a recipe (docs/conception/cuisine.md, § 5), and the "Annuler" of its message.
  # The dialog of the sheet stays open: the form is answered by a Turbo Stream that replaces the ingredients block
  # (same number of people, boxes cleared, badges up to date) with the message and its "Annuler" at the top. A toast
  # of the page could not be seen nor tapped: the dialog is above it. Without JavaScript, a redirect to the list of
  # recipes, where the toast shows.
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
        answer(recipe, servings, message(outcome), undo_ids: outcome.added.map(&:id))
      else
        answer(recipe, servings, t(".nothing_selected"), tone: :alert)
      end
    end

    def destroy
      recipe = find_recipe
      authorize ShoppingItem.new(household: recipe.household), :destroy?
      result = Recipes::RemoveFromShopping.new.call(
        household: recipe.household,
        ids: params.permit(item_ids: [])[:item_ids]
      )

      answer(recipe, recipe.servings_from(params[:servings]), t(".success", count: result.value!))
    end

    private

    def find_recipe
      policy_scope(Recipe).find(params[:recipe_id]).tap { |recipe| authorize recipe, :show? }
    end

    def answer(recipe, servings, message, undo_ids: [], tone: :notice)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "recipe-ingredients",
            partial: "recipes/ingredients_panel",
            locals: {
              recipe:,
              servings:,
              listed_keys: recipe.household.shopping_items.listed.pluck(:key),
              message:,
              message_tone: tone,
              undo_ids:
            }
          )
        end
        format.html { redirect_after(recipe, servings, message, undo_ids, tone) }
      end
    end

    def redirect_after(recipe, servings, message, undo_ids, tone)
      return redirect_to(recipe_path(recipe, servings:), alert: message, status: :see_other) if tone == :alert

      flash[:notice] = message
      flash[:undo_recipe_addition] = { recipe_id: recipe.id, item_ids: undo_ids } if undo_ids.any?
      redirect_to recipes_path, status: :see_other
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
