module Shopping
  # Changes an article from its sheet (name, quantity). Renamed to an article cleared earlier, it takes its place:
  # the cleared line is only kept for "Annuler" and must not block the name.
  class UpdateItem
    include Dry::Monads[:result, :do]

    def call(item:, params:)
      item.assign_attributes(params)

      ActiveRecord::Base.transaction do
        yield drop_cleared_namesake(item)
        yield save(item)
      end
      yield Shopping::RefreshList.new.call(household: item.household)

      Success(item)
    end

    private

    def drop_cleared_namesake(item)
      item.household.shopping_items.cleared.where(key: item.key).where.not(id: item.id).delete_all
      Success()
    end

    def save(item)
      item.save ? Success(item) : Failure[:invalid, item]
    end
  end
end
