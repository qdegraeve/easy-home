# The recipes of the household (ADR 0031, "Cuisine"): the list, the sheet (a modal over the list, a page when visited
# directly), the form. Members add and change them; deleting is for who added one and the managers (RecipePolicy).
class RecipesController < ApplicationController
  include RecipeNotesResponse

  TABS = [ "ingredients", "steps", "notes", "infos" ].freeze

  def index
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :manage?
    recipes = policy_scope(Recipe).where(household: @household)
    @recipes = RecipeStatsQuery.new(recipes).call.includes(:created_by).sort_by { |recipe| favorites_order(recipe) }
    @idea_position = Integer(params[:idea].to_s, 10, exception: false).to_i.abs
    @idea = RecipeIdeasQuery.new(recipes).idea(@idea_position)
  end

  def show
    @recipe = find_recipe
    @tab = TABS.find { |tab| tab == params[:tab] } || TABS.first
    @servings = @recipe.servings_from(params[:servings])
    @listed_keys = listed_shopping_keys(@recipe) if @tab == "ingredients"
    @notes = recipe_notes_locals(@recipe) if @tab == "notes"
    @share_text = share_text(@recipe, @servings) if @tab == "infos"
  end

  def new
    household = current_household
    return redirect_to(new_household_path) unless household

    @recipe = household.recipes.build
    authorize @recipe
    # Two ways to start (a link, or by hand); the form itself is the one by hand.
    render :choose unless params[:write]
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
      notes:,
      source: recipe.source,
      source_url: recipe.source_url
    ).call
  end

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
