module Shopping
  # "Vider les cochés": the articles in the basket leave the list. They stay hidden until the next clearing, so that
  # the toast can bring them back ("Annuler"); the ones of the previous clearing are deleted for good.
  class ClearChecked
    include Dry::Monads[:result, :do]

    def call(household:)
      ids = yield checked_ids(household)

      ActiveRecord::Base.transaction do
        household.shopping_items.cleared.delete_all
        household.shopping_items.where(id: ids).update_all(cleared_at: Time.current)
      end

      Success(ids)
    end

    private

    def checked_ids(household)
      ids = household.shopping_items.in_basket.ids
      ids.any? ? Success(ids) : Failure[:nothing_checked]
    end
  end
end
