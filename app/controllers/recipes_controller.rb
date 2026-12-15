# The recipes of the household (ADR 0031, "Cuisine"): the list, the sheet (a modal over the list, a page when visited
# directly), the form. Members add and change them; deleting is for who added one and the managers (RecipePolicy).
class RecipesController < ApplicationController
  TABS = [ "ingredients", "steps", "infos" ].freeze

  def index
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :manage?
    recipes = policy_scope(Recipe).where(household: @household).includes(:created_by)
    @recipes = recipes.sort_by { |recipe| [ I18n.transliterate(recipe.name).downcase, recipe.id ] }
  end

  def show
    @recipe = find_recipe
    @tab = TABS.find { |tab| tab == params[:tab] } || TABS.first
    @servings = @recipe.servings_from(params[:servings])
    @listed_keys = listed_shopping_keys(@recipe) if @tab == "ingredients"
  end

  def new
    household = current_household
    return redirect_to(new_household_path) unless household

    @recipe = household.recipes.build
    authorize @recipe
  end

  def create
    household = current_household
    return redirect_to(new_household_path) unless household

    @recipe = household.recipes.build(recipe_params)
    @recipe.created_by = Current.user
    authorize @recipe

    if @recipe.save
      redirect_to recipes_path, notice: t(".success", name: @recipe.name)
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @recipe = find_recipe
  end

  def update
    @recipe = find_recipe

    if @recipe.update(recipe_params)
      redirect_to recipes_path, notice: t(".success", name: @recipe.name)
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    recipe = find_recipe
    recipe.destroy!
    redirect_to recipes_path, notice: t(".success", name: recipe.name), status: :see_other
  end

  private

  # The articles already in the shopping list of the household (to buy or in the basket), by key.
  def listed_shopping_keys(recipe)
    policy_scope(ShoppingItem).where(household: recipe.household).listed.pluck(:key)
  end

  def find_recipe
    policy_scope(Recipe).find(params[:id]).tap { |recipe| authorize recipe }
  end

  def recipe_params
    params.expect(
      recipe: [
        :name, :course, :difficulty, :prep_minutes, :cook_minutes, :servings, :vegetarian, :ingredients, :steps,
        :source, :source_url
      ]
    )
  end
end
