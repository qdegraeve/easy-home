# "Vider les cochés" at the end of the shopping, and the "Annuler" of its toast.
class ShoppingClearancesController < ApplicationController
  include ShoppingListResponse

  def create
    household = current_household
    return redirect_to(new_household_path) unless household

    authorize ShoppingItem.new(household:), :clear?
    result = Shopping::ClearChecked.new.call(household:)

    if result.success?
      flash[:undo_shopping_ids] = result.value!
      back_to_list(notice: t(".success", count: result.value!.size))
    else
      back_to_list
    end
  end

  def destroy
    household = current_household
    return redirect_to(new_household_path) unless household

    authorize ShoppingItem.new(household:), :clear?
    result = Shopping::RestoreCleared.new.call(household:, ids: params.permit(item_ids: [])[:item_ids].to_a)

    back_to_list(notice: (t(".success", count: result.value!) if result.success?))
  end
end
