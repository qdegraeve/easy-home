module Shopping
  # Adds what was typed in the field of the list ("3 avocats"). Never a second line for the same article: one already
  # in the list is unchecked and takes the new quantity if one was typed; a cleared one comes back as new, at the end
  # of the list. The name shown is the last one typed. Where it goes: the store given (the chip chosen to prepare the
  # shopping of a store), whatever it was; otherwise, for a new article (or one coming back), the store and aisle kept
  # in the catalogue of the household for it; otherwise "N'importe où". The catalogue then keeps what it became.
  class AddItem
    include Dry::Monads[:result, :do]

    # quantity: given apart from the text (the "Annuler" of an article taken out of the list), it wins.
    # entry: a name and a quantity built by the caller (the ingredients of a recipe), taken as they are instead of
    # being read from a text ("7up" stays "7up"). refresh: false when the caller adds several articles and refreshes
    # the list once at the end (Recipes::AddToShopping).
    # overwrite: false never modifies an article already in the list (to buy or in the basket): it fails with
    # Failure[:exists, item] instead, even when another member adds it at the very same moment. A cleared one comes
    # back as new all the same.
    def call(household:, user:, text: nil, entry: nil, store: nil, quantity: nil, refresh: true, overwrite: true)
      entry ||= Shopping::Entry.parse(text)
      entry = Shopping::Entry.new(entry.name, quantity) if quantity.present?
      item = yield save(household, entry, user, store, overwrite:)
      yield Shopping::RememberProduct.new.call(item:, added: true)
      yield Shopping::RefreshList.new.call(household:) if refresh

      Success(item)
    end

    private

    # Two members adding the same new article at the same instant: the second finds the line of the first, whether
    # the validation or the unique index sees it first. The writing is in a savepoint of its own: the unique index
    # failing aborts only it, never the transaction of a caller adding several articles.
    def save(household, entry, user, store, overwrite:, attempts: 2)
      item = (overwrite ? ShoppingItem : ShoppingItem.lock).find_or_initialize_by(household:, key: entry.key)
      return Failure[:exists, item] if !overwrite && item.persisted? && item.cleared_at.nil?

      fresh = item.new_record? || item.cleared_at.present?
      revive(item, user) if item.cleared_at
      remember(item, household) if fresh
      item.added_by = user if item.new_record?
      item.assign_attributes(name: entry.name, checked_at: nil, checked_by: nil)
      item.quantity = entry.quantity if entry.quantity || item.new_record?
      item.store = store if store
      return Success(item) if ShoppingItem.transaction(requires_new: true) { item.save }
      return save(household, entry, user, store, overwrite:, attempts: attempts - 1) if attempts > 1 && taken?(item)

      Failure[:invalid, item]
    rescue ActiveRecord::RecordNotUnique
      attempts > 1 ? save(household, entry, user, store, overwrite:, attempts: attempts - 1) : raise
    end

    # The list is in the order added: an article typed again after a clearing is a new one.
    def revive(item, user)
      item.assign_attributes(cleared_at: nil, quantity: nil, added_by: user, created_at: Time.current)
    end

    # Typed once, ranged for good: the last store and aisle chosen for this article.
    def remember(item, household)
      product = ShoppingProduct.find_by(household:, key: item.key)
      item.assign_attributes(store_id: product.store_id, aisle: product.aisle) if product
    end

    def taken?(item)
      item.new_record? && item.errors.of_kind?(:key, :taken)
    end
  end
end
