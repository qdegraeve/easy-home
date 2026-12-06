module ShoppingItems
  # The quantity of an article, typed in its row of the list ("2", "500 g"); empty: none.
  class QuantitiesController < ApplicationController
    include ShoppingListResponse

    def update
      item = policy_scope(ShoppingItem).where(household: current_household).listed.find(params[:shopping_item_id])
      authorize item, :update?

      result = Shopping::UpdateItem.new.call(item:, params: { quantity: params.permit(:quantity)[:quantity] })
      return back_to_list if result.success?

      _code, invalid = result.failure
      back_to_list(alert: invalid.errors.full_messages.to_sentence)
    end
  end
end
