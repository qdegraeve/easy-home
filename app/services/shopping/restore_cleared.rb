module Shopping
  # The "Annuler" of "Vider les cochés": the articles come back to the basket, checked as they were. An article typed
  # again since then is already back in the list and is left as it is.
  class RestoreCleared
    include Dry::Monads[:result]

    def call(household:, ids:)
      restored = household.shopping_items.cleared.where(id: ids).update_all(cleared_at: nil)

      restored.positive? ? Success(restored) : Failure[:nothing_restored]
    end
  end
end
