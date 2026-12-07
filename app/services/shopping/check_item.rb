module Shopping
  # Checked in the shop: the article goes to the basket, on every phone of the household.
  class CheckItem
    include Dry::Monads[:result, :do]

    def call(item:, user:)
      item.update!(checked_at: item.checked_at || Time.current, checked_by: item.checked_by || user)
      yield Shopping::RefreshList.new.call(household: item.household)

      Success(item)
    end
  end
end
