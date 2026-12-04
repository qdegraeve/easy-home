module Shopping
  # Unchecked: the article is back in what is left to buy, on every phone of the household.
  class UncheckItem
    include Dry::Monads[:result, :do]

    def call(item:)
      item.update!(checked_at: nil, checked_by: nil)
      yield Shopping::RefreshList.new.call(household: item.household)

      Success(item)
    end
  end
end
