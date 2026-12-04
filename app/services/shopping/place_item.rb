module Shopping
  # "Ranger chez Pharmacie": one tap puts an article just added in a store, or back in "N'importe où" (no store).
  class PlaceItem
    include Dry::Monads[:result, :do]

    def call(item:, store:)
      yield save(item, store)
      yield Shopping::RefreshList.new.call(household: item.household)

      Success(item)
    end

    private

    def save(item, store)
      item.store = store
      item.save ? Success(item) : Failure[:invalid, item]
    end
  end
end
