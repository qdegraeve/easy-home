module Shopping
  # "Retirer de la liste" (the cross of its row, or its sheet): gone from every phone of the household, without being
  # bought. The catalogue keeps where it was, so that "Annuler" (or typing it again) puts it back in its store and
  # aisle.
  class RemoveItem
    include Dry::Monads[:result, :do]

    def call(item:)
      yield Shopping::RememberProduct.new.call(item:)
      item.destroy!
      yield Shopping::RefreshList.new.call(household: item.household)

      Success(item)
    end
  end
end
