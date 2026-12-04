module Shopping
  # Deletes a store: its articles stay in the list, "N'importe où" (the foreign key empties their store).
  class RemoveStore
    include Dry::Monads[:result, :do]

    def call(store:)
      store.destroy!
      yield Shopping::RefreshList.new.call(household: store.household)

      Success(store)
    end
  end
end
