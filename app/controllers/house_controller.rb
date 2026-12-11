# The "+" of the wall: what to add.
class HouseController < ApplicationController
  def new
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :manage?
  end
end
