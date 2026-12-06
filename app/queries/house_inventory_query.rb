# The inventory of "Maison" (UX review v3): how many plants, equipment, tasks of the house itself and practical infos
# a household has. Shown on the Maison page and, on a computer, in its column beside the lists it leads to.
#
#   HouseInventoryQuery.new(plants: policy_scope(Plant), ...).call(household:, with_analyses: true)
#   => #<data HouseInventoryQuery::Inventory plants_count: 5, plants_shown: true, analyses_to_review: 1, ...>
class HouseInventoryQuery
  Inventory = Data.define(
    :plants_count,
    :plants_shown,
    :analyses_to_review,
    :equipment_count,
    :house_tasks_count,
    :infos_count
  )

  def initialize(plants: Plant.all, equipment: Equipment.all, tasks: Task.all, infos: HouseholdInfo.all)
    @plants = plants
    @equipment = equipment
    @tasks = tasks
    @infos = infos
  end

  # with_analyses: false for whom the analyses are not (a guest, ADR 0019).
  def call(household:, with_analyses:)
    plants = @plants.where(household:).active.includes(:location, :analyses).to_a
    house_tasks = @tasks.where(household:).without_subject
    Inventory.new(
      plants_count: plants.size,
      # An archived plant keeps the row: the list of plants is where it is restored.
      plants_shown: plants.any? || @plants.where(household:).archived.exists?,
      analyses_to_review: with_analyses ? plants.count(&:place_change_since_analysis) : 0,
      equipment_count: @equipment.where(household:).count,
      house_tasks_count: house_tasks.to_do.count + house_tasks.active.on_demand.count,
      infos_count: @infos.where(household:).count
    )
  end
end
