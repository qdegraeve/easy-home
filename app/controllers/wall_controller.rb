# The wall, the first page: a poster per section (Section), each telling the one thing useful now, and what to do first
# today with its "C'est fait".
class WallController < ApplicationController
  SHOPPING_LINES = 3
  HOUSE_LINES = 2

  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household
    @today = Time.zone.today
    @due = DueOccurrencesQuery.new(policy_scope(TaskOccurrence)).call(household_ids: @household.id)
      .includes(task: { subject: :location }).order(:due_at, :id).to_a
    @items = TodayItem.list(@due)
    load_tomorrow
    load_shopping
    load_house
    load_contacts
    load_recipes
  end

  private

  def load_tomorrow
    tomorrow = @today.tomorrow
    entries = CalendarQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
      .call(household_ids: @household.id, from: tomorrow, to: tomorrow)
    @tomorrow_count = helpers.day_chips(tomorrow, entries[tomorrow]).size
  end

  def load_shopping
    items = policy_scope(ShoppingItem).where(household: @household, checked_at: nil, cleared_at: nil)
    @shopping_count = items.count
    @shopping_names = items.order(created_at: :desc, id: :desc).limit(SHOPPING_LINES).pluck(:name)
  end

  # The addresses poster speaks for the whole community, and is only shown to who manages the household.
  def load_contacts
    @contacts_count = policy_scope(Contact).count
  end

  # The recipes poster speaks for the whole community, the active household first (ADR 0033).
  def load_recipes
    recipes = policy_scope(Recipe)
    @recipes_count = recipes.count
    @recipe_idea = RecipeIdeasQuery.new(recipes, preferred_household: @household).idea(0)
  end

  # The next tasks of the house itself, after today.
  def load_house
    @house_tasks = policy_scope(Task).where(household: @household).without_subject.to_do
      .includes(:pending_occurrence).where("task_occurrences.due_at >= ?", @today.tomorrow.in_time_zone)
      .order("task_occurrences.due_at", :id).limit(HOUSE_LINES)
  end
end
