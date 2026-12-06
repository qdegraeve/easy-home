# "Maison": the inventory of the household, by domain (equipment, the tasks of the house itself, plants when there
# are some: UX review v3). "new" is the "+" of Maison: what to add.
class HouseController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household
    @inventory = house_inventory(@household)
  end

  def new
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :manage?
  end
end
