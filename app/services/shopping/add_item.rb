module Shopping
  # Adds what was typed in the field of the list ("3 avocats"). Never a second line for the same article: one already
  # in the list is unchecked and takes the new quantity if one was typed; a cleared one comes back as new, at the end
  # of the list. The name shown is the last one typed.
  class AddItem
    include Dry::Monads[:result, :do]

    def call(household:, user:, text:)
      entry = Shopping::Entry.parse(text)
      item = yield save(household, entry, user)
      yield Shopping::RefreshList.new.call(household:)

      Success(item)
    end

    private

    # Two members adding the same new article at the same instant: the second finds the line of the first, whether
    # the validation or the unique index sees it first.
    def save(household, entry, user, attempts: 2)
      item = ShoppingItem.find_or_initialize_by(household:, key: entry.key)
      revive(item, user) if item.cleared_at
      item.added_by = user if item.new_record?
      item.assign_attributes(name: entry.name, checked_at: nil, checked_by: nil)
      item.quantity = entry.quantity if entry.quantity || item.new_record?
      return Success(item) if item.save
      return save(household, entry, user, attempts: attempts - 1) if attempts > 1 && taken?(item)

      Failure[:invalid, item]
    rescue ActiveRecord::RecordNotUnique
      attempts > 1 ? save(household, entry, user, attempts: attempts - 1) : raise
    end

    # The list is in the order added: an article typed again after a clearing is a new one.
    def revive(item, user)
      item.assign_attributes(cleared_at: nil, quantity: nil, added_by: user, created_at: Time.current)
    end

    def taken?(item)
      item.new_record? && item.errors.of_kind?(:key, :taken)
    end
  end
end
