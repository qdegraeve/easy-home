# "Maison": the inventory of the household, by domain (equipment, the tasks of the house itself, plants when there
# are some: UX review v3). "new" is the "+" of Maison: what to add.
class HouseController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household
    plants = policy_scope(Plant).where(household: @household).active.includes(:location, :analyses).to_a
    @plants_count = plants.size
    # An archived plant keeps the row: the list of plants is where it is restored.
    @plants_shown = @plants_count.positive? || policy_scope(Plant).where(household: @household).archived.exists?
    # Analyses are not a guest's (ADR 0019).
    @analyses_to_review = policy(@household).manage? ? plants.count(&:place_change_since_analysis) : 0
    @equipment_count = policy_scope(Equipment).where(household: @household).count
    house_tasks = policy_scope(Task).where(household: @household).without_subject
    @house_tasks_count = house_tasks.to_do.count + house_tasks.active.on_demand.count
    @infos_count = policy_scope(HouseholdInfo).where(household: @household).count
  end

  def new
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :manage?
  end
end
