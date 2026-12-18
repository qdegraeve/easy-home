module Households
  class SelectionsController < ApplicationController
    # return_to: the page the switch was asked from; it lands on the same section of the new household.
    def create
      household = policy_scope(Household).find(params[:household_id])
      authorize household, :show?

      switch_household!(household)
      redirect_to helpers.section_landing_path(params[:return_to]), status: :see_other
    end
  end
end
