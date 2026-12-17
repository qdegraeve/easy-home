module Plants
  # Moves a plant to another location, dragged from the list of plants (blank location_id: "Sans emplacement").
  class LocationsController < ApplicationController
    def update
      plant = policy_scope(Plant).find(params[:plant_id])
      authorize plant
      location = plant.household.locations.find(params[:location_id]) if params[:location_id].present?

      plant.update!(location:)
      redirect_to(
        plants_path,
        notice: t(".success", name: plant.name, location: location&.name || t("plants.index.no_location")),
        status: :see_other
      )
    end
  end
end
