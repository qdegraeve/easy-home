# The recipes of the community (ADR 0031, "Cuisine"; ADR 0033): the list of every household of the user, the sheet (a
# modal over the list, a page when visited directly), the form. Members add and change them; deleting is for who added
# one and the managers (RecipePolicy). Opening a recipe never changes the active household.
class RecipesController < ApplicationController
  include RecipeNotesResponse
  include HouseholdChoice

  TABS = [ "ingredients", "steps", "notes", "infos" ].freeze

  def index
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize Recipe
    recipes = policy_scope(Recipe)
    @recipes = RecipeStatsQuery.new(recipes).call.includes(:created_by, :household)
      .sort_by { |recipe| favorites_order(recipe) }
    @kitchens = RecipePolicy::Scope.new(Current.user, Recipe).households.order(:name, :id)
    @creatable_households = creatable_households(Recipe)
    @idea_position = Integer(params[:idea].to_s, 10, exception: false).to_i.abs
    @idea = RecipeIdeasQuery.new(recipes, preferred_household: @household).idea(@idea_position)
  end

  def show
    @recipe = find_recipe
    @tab = TABS.find { |tab| tab == params[:tab] } || TABS.first
    @servings = @recipe.servings_from(params[:servings])
    @shopping_household = shopping_household if @tab == "ingredients"
    @listed_keys = listed_shopping_keys(@shopping_household) if @shopping_household
    @notes = recipe_notes_locals(@recipe) if @tab == "notes"
    @share_text = share_text(@recipe, @servings) if @tab == "infos"
  end

  def new
    return redirect_to(new_household_path) unless current_household

    @recipe = household_for_new(Recipe, nil).recipes.build
    authorize @recipe
    @households = creatable_households(Recipe)
  end

  def create
    return redirect_to(new_household_path) unless current_household

    @recipe = household_for_new(Recipe, params[:household_id]).recipes.build(recipe_params)
    @recipe.created_by = Current.user
    authorize @recipe

    if @recipe.save
      redirect_to recipes_path, notice: t(".success", name: @recipe.name)
    else
      @households = creatable_households(Recipe)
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

  # "Préférées du foyer": the best average opinion first, those without any last, then by name (the order the page
  # starts with; recipe_list_controller.js sorts it again on a choice).
  def favorites_order(recipe)
    [ -(recipe.average_rating || -1), I18n.transliterate(recipe.name).downcase, recipe.id ]
  end

  # What "Partager" shows: the recipe for the chosen number of people, with the notes of the household.
  def share_text(recipe, servings)
    notes = comments_of(recipe).map { |comment| [ comment.author&.display_name&.split&.first, comment.body ] }
    notes.each { |note| note[0] ||= t("recipes.share_text.former_member") }

    Recipes::ShareText.new(
      name: recipe.name,
      servings:,
      base_servings: recipe.servings,
      ingredient_lines: recipe.parsed_ingredient_lines,
      step_lines: recipe.step_lines,
      good_to_know: recipe.good_to_know,
      notes:,
      source: recipe.source,
      source_url: recipe.source_url
    ).call
  end

  # Where the missing ingredients go: the shopping list of the active household, where the user cooks, whatever the
  # household of the recipe. nil when the user may not add to it: the sheet then has no "Ajouter aux courses".
  def shopping_household
    household = current_household
    household if policy(ShoppingItem.new(household:)).create?
  end

  # The articles already in the shopping list of the household (to buy or in the basket), by key.
  def listed_shopping_keys(household)
    policy_scope(ShoppingItem).where(household:).listed.pluck(:key)
  end

  def find_recipe
    policy_scope(Recipe).find(params[:id]).tap { |recipe| authorize recipe }
  end

  def recipe_params
    params.expect(
      recipe: [
        :name, :course, :difficulty, :prep_minutes, :cook_minutes, :servings, :vegetarian, :ingredients, :steps,
        :good_to_know, :source, :source_url
      ]
    )
  end
end
