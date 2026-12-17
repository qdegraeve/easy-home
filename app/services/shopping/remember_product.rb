module Shopping
  # Keeps in the catalogue of the household what an article has become: its name, its store and its aisle (the last
  # choice is the one kept: the toothpaste bought at the pharmacy this time goes there next time). An article added
  # also dates its last addition, which orders the autocomplete.
  class RememberProduct
    include Dry::Monads[:result]

    def call(item:, added: false, attempts: 2)
      product = ShoppingProduct.find_or_initialize_by(household_id: item.household_id, key: item.key)
      product.assign_attributes(name: item.name, store_id: item.store_id, aisle: item.aisle)
      product.last_added_at = Time.current if added || product.new_record?
      ShoppingProduct.transaction(requires_new: true) { product.save! }

      Success(product)
    rescue ActiveRecord::RecordNotUnique
      attempts > 1 ? call(item:, added:, attempts: attempts - 1) : raise
    end
  end
end
