module Shopping
  # The articles of a basket cleared count one purchase more (or one less, when the clearing is undone): the most
  # bought come first in the autocomplete.
  class CountPurchases
    include Dry::Monads[:result]

    def call(household:, keys:, by: 1)
      ShoppingProduct
        .where(household:, key: keys)
        .update_all([ "purchases_count = GREATEST(purchases_count + ?, 0)", by ])

      Success()
    end
  end
end
