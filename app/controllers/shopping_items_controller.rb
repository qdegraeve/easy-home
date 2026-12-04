# "Courses" (docs/conception/liste-de-courses.md): the shopping list of the current household, a tab of its own.
# Adding must be immediate: a name and Enter, nothing else asked; the page comes back refreshed by morphing, the field
# keeps the focus. edit is the sheet of an article (a modal in the Android app). A guest reaches the tab in the
# Android app (its tabs are the same for everyone): a page says the list is the members'.
#
# A store chip (?store=3, ?store=all for every store) shows that store and "N'importe où", and is where the articles
# typed go. It is kept on the phone (a cookie), not in the database: each member chooses their own.
class ShoppingItemsController < ApplicationController
  include ShoppingListResponse

  STORE_COOKIE = :shopping_store

  def index
    @household = current_household
    return redirect_to(new_household_path) unless @household
    return render(:closed, status: :forbidden) unless policy(ShoppingItem.new(household: @household)).index?

    @stores = stores.to_a
    @selected_store = selected_store
    items = household_items.listed.includes(:added_by).order(:created_at, :id).to_a
    @in_basket, to_buy = items.partition(&:checked?)
    @aisles = Shopping::Aisles.for(household_items.distinct.pluck(:aisle))
    @groups = Shopping::Groups.new(items: to_buy, stores: @stores, aisles: @aisles, selected: @selected_store).to_a
  end

  def create
    household = current_household
    return redirect_to(new_household_path) unless household

    authorize ShoppingItem.new(household:)
    store = stores.find_by(id: params.dig(:shopping_item, :store_id).presence)
    result = Shopping::AddItem.new.call(household:, user: Current.user, text: params.dig(:shopping_item, :name), store:)

    if result.success?
      # Without a store, the page offers the stores for a few seconds: "Ranger chez …" (background_submit).
      response.set_header("X-Background-Reveal", "place-#{result.value!.id}") unless result.value!.store_id
      back_to_list
    else
      _code, item = result.failure
      back_to_list(alert: item.errors.full_messages.to_sentence)
    end
  end

  def edit
    @item = find_item
    @stores = stores.to_a
    @aisles = Shopping::Aisles.for(household_items.distinct.pluck(:aisle))
  end

  def update
    @item = find_item
    result = Shopping::UpdateItem.new.call(item: @item, params: item_params)

    if result.success?
      back_to_list(notice: t(".success", name: @item.name))
    else
      @stores = stores.to_a
      @aisles = Shopping::Aisles.for(household_items.distinct.pluck(:aisle))
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    item = find_item
    Shopping::RemoveItem.new.call(item:)
    back_to_list(notice: t(".success", name: item.name))
  end

  private

  def household_items
    policy_scope(ShoppingItem).where(household: current_household)
  end

  def stores
    policy_scope(Store).where(household: current_household).ordered
  end

  # The chip chosen: from the address when one is tapped (kept in the cookie), else the one kept.
  def selected_store
    if params.key?(:store)
      store = @stores.find { |candidate| candidate.id.to_s == params[:store] }
      store ? cookies.permanent[STORE_COOKIE] = store.id : cookies.delete(STORE_COOKIE)
      store
    else
      @stores.find { |candidate| candidate.id.to_s == cookies[STORE_COOKIE].to_s }
    end
  end

  def find_item
    policy_scope(ShoppingItem).listed.find(params[:id]).tap { |item| authorize item }
  end

  # The aisle is one of the chips of the sheet, or another typed in "Autre rayon".
  def item_params
    permitted = params.expect(shopping_item: [ :name, :quantity, :store_id, :aisle, :other_aisle ])
    other = permitted.delete(:other_aisle)
    permitted[:aisle] = other if other.present?
    permitted[:store] = stores.find_by(id: permitted.delete(:store_id).presence) if permitted.key?(:store_id)
    permitted
  end
end
