module Shopping
  # Adds what was typed in the field of the list ("3 avocats"). Never a second line for the same article: one already
  # in the list is unchecked and takes the new quantity if one was typed; a cleared one comes back as new. The name
  # shown is the last one typed.
  class AddItem
    include Dry::Monads[:result, :do]

    def call(household:, user:, text:)
      entry = Shopping::Entry.parse(text)
      item = yield save(household, entry, user)

      Success(item)
    end

    private

    # Two members adding the same new article at the same instant: the second finds the line of the first.
    def save(household, entry, user, attempts: 2)
      item = ShoppingItem.find_or_initialize_by(household:, key: entry.key)
      fresh = item.new_record? || item.cleared_at.present?
      item.assign_attributes(name: entry.name, checked_at: nil, checked_by: nil, cleared_at: nil)
      item.added_by = user if fresh
      item.quantity = entry.quantity if fresh || entry.quantity
      item.save ? Success(item) : Failure[:invalid, item]
    rescue ActiveRecord::RecordNotUnique
      attempts > 1 ? save(household, entry, user, attempts: attempts - 1) : raise
    end
  end
end
