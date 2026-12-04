module ShoppingItems
  # Checked in the shop (it goes to the basket, at the bottom), or unchecked by mistake.
  class ChecksController < ApplicationController
    include ShoppingListResponse

    def create
      find_item.update!(checked_at: Time.current, checked_by: Current.user)
      back_to_list
    end

    def destroy
      find_item.update!(checked_at: nil, checked_by: nil)
      back_to_list
    end

    private

    def find_item
      policy_scope(ShoppingItem).listed.find(params[:shopping_item_id]).tap { |item| authorize item, :check? }
    end
  end
end
