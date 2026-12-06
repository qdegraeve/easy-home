module ShoppingItems
  # "Ranger chez Pharmacie": the store of an article just added, in one tap (no store: "N'importe où"). A store that
  # is not the household's, or no longer exists, is refused: the article keeps its place.
  class PlacementsController < ApplicationController
    include ShoppingListResponse

    def update
      item = policy_scope(ShoppingItem).where(household: current_household).listed.find(params[:shopping_item_id])
      authorize item, :place?
      store = params[:store_id].presence && policy_scope(Store).where(household: item.household).find(params[:store_id])

      result = Shopping::PlaceItem.new.call(item:, store:)
      return back_to_list if result.success?

      _code, invalid = result.failure
      render plain: invalid.errors.full_messages.to_sentence, status: :unprocessable_content
    end
  end
end
