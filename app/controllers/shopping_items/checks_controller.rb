module ShoppingItems
  # Checked in the shop (it goes to the basket, at the bottom), or unchecked by mistake.
  class ChecksController < ApplicationController
    include ShoppingListResponse

    def create
      Shopping::CheckItem.new.call(item: find_item, user: Current.user)
      back_to_list
    end

    def destroy
      Shopping::UncheckItem.new.call(item: find_item)
      back_to_list
    end

    private

    def find_item
      policy_scope(ShoppingItem).listed.find(params[:shopping_item_id]).tap { |item| authorize item, :check? }
    end
  end
end
