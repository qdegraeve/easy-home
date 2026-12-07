module Shopping
  # "Vider les cochés": the articles in the basket leave the list. They stay hidden until the next clearing, so that
  # the toast can bring them back ("Annuler"); the ones of the previous clearing are deleted for good. The household is
  # locked: two clearings at once (a double tap, two phones) must not delete what the first one just cleared. Each
  # article cleared counts one purchase more in the catalogue.
  class ClearChecked
    include Dry::Monads[:result, :do]

    def call(household:)
      ids = household.with_lock do
        ids = yield checked_ids(household)
        household.shopping_items.cleared.delete_all
        household.shopping_items.where(id: ids).update_all(cleared_at: Time.current)
        yield Shopping::CountPurchases.new.call(household:, keys: household.shopping_items.where(id: ids).pluck(:key))
        ids
      end
      yield Shopping::RefreshList.new.call(household:)

      Success(ids)
    end

    private

    def checked_ids(household)
      ids = household.shopping_items.in_basket.ids
      ids.any? ? Success(ids) : Failure[:nothing_checked]
    end
  end
end
