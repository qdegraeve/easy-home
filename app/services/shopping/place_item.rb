module Shopping
  # "Ranger chez Pharmacie": one tap puts an article just added in a store, or back in "N'importe où" (no store); the
  # catalogue keeps it for the next time.
  class PlaceItem
    include Dry::Monads[:result, :do]

    def call(item:, store:)
      yield save(item, store)
      yield Shopping::RememberProduct.new.call(item:)
      yield Shopping::RefreshList.new.call(household: item.household)

      Success(item)
    end

    private

    # A store deleted by another member meanwhile: refused, not an error page.
    def save(item, store)
      item.store = store
      item.save ? Success(item) : Failure[:invalid, item]
    rescue ActiveRecord::InvalidForeignKey
      item.errors.add(:store, :invalid)
      Failure[:invalid, item]
    end
  end
end
