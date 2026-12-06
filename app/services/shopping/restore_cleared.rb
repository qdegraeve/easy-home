module Shopping
  # The "Annuler" of "Vider les cochés": the articles come back to the basket, checked as they were. An article typed
  # again since then is already back in the list and is left as it is. Their purchase is no longer counted.
  class RestoreCleared
    include Dry::Monads[:result, :do]

    def call(household:, ids:)
      # Locked like the clearing: two "Annuler" at once (a double tap, two phones) count back once.
      keys = household.with_lock do
        keys = yield restore(household, ids)
        yield Shopping::CountPurchases.new.call(household:, keys:, by: -1)
        keys
      end
      yield Shopping::RefreshList.new.call(household:)

      Success(keys.size)
    end

    private

    def restore(household, ids)
      items = household.shopping_items.cleared.where(id: ids)
      keys = items.pluck(:key)
      items.update_all(cleared_at: nil)
      keys.any? ? Success(keys) : Failure[:nothing_restored]
    end
  end
end
