module Households
  # "Changer de foyer": the households of the account, to choose one (ADR 0033). A dialog over the page, a page of its
  # own without the frame.
  class SwitchersController < ApplicationController
    def show
      @households = policy_scope(Household).order(:name, :id)
      @memberships = Current.user.household_members.where(household: @households).index_by(&:household_id)
      @current_household = current_household
      @return_to = helpers.safe_return_path(params[:return_to])
    end
  end
end
