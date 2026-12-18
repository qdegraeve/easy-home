class HouseholdsController < ApplicationController
  def index
    @households = policy_scope(Household).order(:name, :id)
    @memberships = Current.user.household_members.index_by(&:household_id)
    @current_household = current_household
  end

  def new
    @household = Household.new
    authorize @household
  end

  def create
    authorize Household

    result = Households::Create.new.call(user: Current.user, params: household_params)

    if result.success?
      household = result.value!
      session[:household_id] = household.id
      redirect_to root_path, notice: t(".success", name: household.name)
    else
      _code, @household = result.failure
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @household = policy_scope(Household).find(params[:id])
    authorize @household
  end

  def update
    @household = policy_scope(Household).find(params[:id])
    authorize @household

    result = Households::Update.new.call(household: @household, params: update_params)

    if result.success?
      redirect_to edit_household_path(@household), notice: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def household_params
    params.expect(household: [ :name, :time_zone ])
  end

  def update_params
    params.expect(household: [ :address, :latitude, :longitude, :altitude_m, :time_zone ])
  end
end
