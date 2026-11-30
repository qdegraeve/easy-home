# The locations of the plants (exposure, shelter, rain), managed from the list of plants: they serve nothing else.
class LocationsController < ApplicationController
  def index
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :edit?
    @location = Location.new(household: @household)
  end

  def create
    @household = policy_scope(Household).find(params[:household_id])
    @location = Location.new(location_params.merge(household: @household))
    authorize @location

    if @location.save
      redirect_to locations_path, notice: t(".success", name: @location.name)
    else
      render :index, status: :unprocessable_content
    end
  end

  def edit
    @location = find_location
    @analysed_plants_count = analysed_plants_count(@location)
  end

  # A change of exposure or shelter makes the analyses of its plants to review (Plant#place_change_since_analysis).
  def update
    @location = find_location

    if @location.update(location_params)
      redirect_to locations_path, notice: t(".success", name: @location.name)
    else
      @analysed_plants_count = analysed_plants_count(@location)
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    location = find_location

    location.destroy!
    redirect_to locations_path, notice: t(".success", name: location.name)
  end

  private

  def find_location
    Location.where(household: policy_scope(Household)).find(params[:id]).tap { |location| authorize location }
  end

  # Plants whose analyses would be signalled to review on a change: active, with a finished analysis that recorded
  # its place.
  def analysed_plants_count(location)
    location.plants.active.joins(:analyses).merge(PlantAnalysis.done.where.not(place: nil)).distinct.count
  end

  def location_params
    params.expect(location: [ :name, :exposure, :sheltered, :rain_exposed ])
  end
end
