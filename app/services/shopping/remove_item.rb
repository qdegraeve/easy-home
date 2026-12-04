module Shopping
  # "Retirer de la liste", from the sheet of the article: gone from every phone of the household.
  class RemoveItem
    include Dry::Monads[:result, :do]

    def call(item:)
      item.destroy!
      yield Shopping::RefreshList.new.call(household: item.household)

      Success(item)
    end
  end
end
