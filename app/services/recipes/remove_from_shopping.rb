module Recipes
  # The "Annuler" of "Ajouter aux courses": takes out of the list the articles that action created or brought back,
  # those still to buy. One bought since (checked) stays, and so does any article of another household.
  class RemoveFromShopping
    include Dry::Monads[:result]

    def call(household:, ids:)
      items = household.shopping_items.to_buy.where(id: ids).order(:id).to_a
      items.each { |item| Shopping::RemoveItem.new.call(item:) }

      Success(items.size)
    end
  end
end
