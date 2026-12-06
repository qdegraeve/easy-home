module Shopping
  # Changes an article from its sheet: name, quantity, store, aisle. Renamed to an article cleared earlier, it takes
  # its place: the cleared line is only kept for "Annuler" and must not block the name. The store is one of the
  # household's (blank: "N'importe où"; another one is refused). An aisle typed ("other_aisle") wins over the chip,
  # and takes the spelling of an aisle already known ("frais" is "Frais"). The catalogue keeps the new choice.
  class UpdateItem
    include Dry::Monads[:result, :do]

    def call(item:, params:)
      item.assign_attributes(params.except(:store_id, :aisle, :other_aisle))
      yield place(item, params)
      item.aisle = known_aisle(item, params[:other_aisle].presence || params[:aisle]) if params.key?(:aisle)

      ActiveRecord::Base.transaction do
        yield drop_cleared_namesake(item)
        yield save(item)
      end
      yield Shopping::RememberProduct.new.call(item:)
      yield Shopping::RefreshList.new.call(household: item.household)

      Success(item)
    end

    private

    def place(item, params)
      return Success() unless params.key?(:store_id)

      store_id = params[:store_id].presence
      item.store = store_id && item.household.stores.find_by(id: store_id)
      return Success() if item.store || store_id.nil?

      item.errors.add(:store, :invalid)
      Failure[:invalid, item]
    end

    def known_aisle(item, aisle)
      return if aisle.blank?

      key = NameKey.call(aisle)
      known = Aisles.for(item.household.shopping_items.distinct.pluck(:aisle))
      known.find { |candidate| NameKey.call(candidate) == key } || aisle
    end

    def drop_cleared_namesake(item)
      item.household.shopping_items.cleared.where(key: item.key).where.not(id: item.id).delete_all
      Success()
    end

    # A store deleted by another member meanwhile: refused, not an error page.
    def save(item)
      item.save ? Success(item) : Failure[:invalid, item]
    rescue ActiveRecord::InvalidForeignKey
      item.errors.add(:store, :invalid)
      Failure[:invalid, item]
    end
  end
end
