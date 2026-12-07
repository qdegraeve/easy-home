# The stores of the shopping list (docs/conception/liste-de-courses.md, § 2): added from the "+" chip of the list
# (its store is then chosen), renamed and deleted from "Magasins". Deleting one puts its articles in "N'importe où".
class StoresController < ApplicationController
  def index
    household = current_household
    return redirect_to(new_household_path) unless household

    authorize Store.new(household:)
    @stores = policy_scope(Store).where(household:).ordered.to_a
    @counts = policy_scope(ShoppingItem).where(household:).listed.where(store: @stores).group(:store_id).count
  end

  def new
    household = current_household
    return redirect_to(new_household_path) unless household

    @store = household.stores.build
    authorize @store
  end

  def create
    household = current_household
    return redirect_to(new_household_path) unless household

    @store = Store.new(household:)
    authorize @store
    result = Shopping::SaveStore.new.call(store: @store, params: store_params)

    if result.success?
      redirect_to shopping_items_path(store: @store.id), notice: t(".success", name: @store.name), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @store = find_store
  end

  def update
    @store = find_store
    result = Shopping::SaveStore.new.call(store: @store, params: store_params)

    if result.success?
      redirect_to stores_path, notice: t(".success", name: @store.name), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    store = find_store
    Shopping::RemoveStore.new.call(store:)
    redirect_to stores_path, notice: t(".success", name: store.name), status: :see_other
  end

  private

  def find_store
    policy_scope(Store).find(params[:id]).tap { |store| authorize store }
  end

  def store_params
    params.expect(store: [ :name ])
  end
end
