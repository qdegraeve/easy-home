module Shopping
  # Adds a store to the household, or renames one; every list shown is refreshed (its chips, its groups).
  class SaveStore
    include Dry::Monads[:result, :do]

    def call(store:, params:)
      store.assign_attributes(params)
      yield save(store)
      yield Shopping::RefreshList.new.call(household: store.household)

      Success(store)
    end

    private

    def save(store)
      store.save ? Success(store) : Failure[:invalid, store]
    rescue ActiveRecord::RecordNotUnique
      store.errors.add(:name, :taken)
      Failure[:invalid, store]
    end
  end
end
