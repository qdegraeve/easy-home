# "Courses" (docs/conception/liste-de-courses.md): the shopping list of the current household, a tab of its own.
# Adding must be immediate: a name and Enter, nothing else asked; the page comes back refreshed by morphing, the field
# keeps the focus. edit is the sheet of an article (a modal in the Android app). A guest reaches the tab in the
# Android app (its tabs are the same for everyone): a page says the list is the members'.
class ShoppingItemsController < ApplicationController
  include ShoppingListResponse

  def index
    @household = current_household
    return redirect_to(new_household_path) unless @household

    return render(:closed, status: :forbidden) unless policy(ShoppingItem.new(household: @household)).index?

    items = policy_scope(ShoppingItem).where(household: @household).listed.includes(:added_by).order(:created_at, :id)
    @in_basket, @to_buy = items.partition(&:checked?)
  end

  def create
    household = current_household
    return redirect_to(new_household_path) unless household

    authorize ShoppingItem.new(household:)
    result = Shopping::AddItem.new.call(household:, user: Current.user, text: params.dig(:shopping_item, :name))

    if result.success?
      back_to_list
    else
      _code, item = result.failure
      back_to_list(alert: item.errors.full_messages.to_sentence)
    end
  end

  def edit
    @item = find_item
  end

  def update
    @item = find_item
    result = Shopping::UpdateItem.new.call(item: @item, params: item_params)

    if result.success?
      back_to_list(notice: t(".success", name: @item.name))
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    item = find_item
    Shopping::RemoveItem.new.call(item:)
    back_to_list(notice: t(".success", name: item.name))
  end

  private

  def find_item
    policy_scope(ShoppingItem).listed.find(params[:id]).tap { |item| authorize item }
  end

  def item_params
    params.expect(shopping_item: [ :name, :quantity ])
  end
end
