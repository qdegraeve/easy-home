# "Courses" (docs/conception/liste-de-courses.md): the shopping list of the current household, a tab of its own.
# Adding must be immediate: a name and Enter, nothing else asked; the page comes back refreshed by morphing, the field
# keeps the focus. edit is the sheet of an article (a modal in the Android app). A guest without the list reaches
# the tab in the Android app (its tabs are the same for everyone): a page says the list is the household's.
#
# A store chip shows that store and "N'importe où", and is where the articles typed go. It is chosen in the page
# itself, without a request (store_filter_controller.js), and kept on the phone in a cookie the page writes, not in
# the database: each member chooses their own. The page is rendered with the chip of the cookie, so that a refresh
# (morph) or a later visit shows the same. Without JavaScript the chips are links (?store=3, ?store=all).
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
    # A computer shows every store, even without articles, to add into it from its column.
    @columns = Shopping::Groups.new(items: to_buy, stores: @stores, aisles: @aisles).columns
    @catalogue = { products: catalogue_products, inList: items.map(&:key) }
  end

  def create
    household = current_household
    return redirect_to(new_household_path) unless household

    authorize ShoppingItem.new(household:)
    store = stores.find_by(id: params.dig(:shopping_item, :store_id).presence)
    result = Shopping::AddItem.new.call(
      household:,
      user: Current.user,
      text: params.dig(:shopping_item, :name),
      store:,
      quantity: params.dig(:shopping_item, :quantity)
    )

    if result.success?
      # Without a store, the page offers the stores for a few seconds: "Où l'acheter ?" (background_submit).
      response.set_header("X-Background-Place", result.value!.id.to_s) unless result.value!.store_id
      back_to_list(**added_from_elsewhere(result.value!))
    else
      _code, item = result.failure
      back_to_list(alert: item.errors.full_messages.to_sentence, to: return_path)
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
    # "Annuler" in the toast adds it back, with its quantity and its store (its aisle comes from the catalogue).
    flash[:undo_shopping_removal] = { name: item.name, quantity: item.quantity, store_id: item.store_id }
    back_to_list(notice: t(".success", name: item.name))
  end

  private

  def household_items
    policy_scope(ShoppingItem).where(household: current_household)
  end

  def stores
    policy_scope(Store).where(household: current_household).ordered
  end

  # The chip chosen: the one kept in the cookie, or from the address without JavaScript (then kept in the cookie).
  def selected_store
    if params.key?(:store)
      store = @stores.find { |candidate| candidate.id.to_s == params[:store] }
      store ? cookies.permanent[STORE_COOKIE] = store.id : cookies.delete(STORE_COOKIE)
      store
    else
      @stores.find { |candidate| candidate.id.to_s == cookies[STORE_COOKIE].to_s }
    end
  end

  # The autocomplete, searched in the phone (docs/conception/liste-de-courses.md, § 7): one query, sent with the page.
  def catalogue_products
    store_names = @stores.to_h { |store| [ store.id, store.name ] }
    products = policy_scope(ShoppingProduct).where(household: current_household).for_autocomplete
    products.pluck(:name, :key, :store_id, :aisle, :purchases_count).map do |name, key, store_id, aisle, purchases|
      { name:, key:, store: store_names[store_id], aisle:, purchases: }
    end
  end

  # Added from the sheet of a task: back there, saying it.
  def added_from_elsewhere(item)
    return {} unless return_path

    { notice: t(".added", name: item.name), to: return_path }
  end

  def return_path
    helpers.safe_return_path(params[:return_to])
  end

  def find_item
    household_items.listed.find(params[:id]).tap { |item| authorize item }
  end

  def item_params
    params.expect(shopping_item: [ :name, :quantity, :store_id, :aisle, :other_aisle ])
  end
end
