module ShoppingItems
  # "Ranger chez Pharmacie": the store of an article just added, in one tap (or back to "N'importe où").
  class PlacementsController < ApplicationController
    include ShoppingListResponse

    def update
      item = policy_scope(ShoppingItem).listed.find(params[:shopping_item_id])
      authorize item, :place?
      store = policy_scope(Store).where(household: item.household).find_by(id: params[:store_id].presence)

      Shopping::PlaceItem.new.call(item:, store:)
      back_to_list
    end
  end
end
