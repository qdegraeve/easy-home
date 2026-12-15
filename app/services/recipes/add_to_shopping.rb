module Recipes
  # "Ajouter aux courses" from the sheet of a recipe (docs/conception/cuisine.md, § 5): the ingredients chosen, for
  # the number of people wanted, go to the shopping list of the household. Unlike Shopping::AddItem alone, an article
  # already in the list (to buy or in the basket) is left untouched: not unchecked, not changed, not added up. The
  # others are added with their name and their recomputed quantity as they are (a built Shopping::Entry); a cleared
  # one comes back as new. One refused (name too long) is reported and the others are added. The list is refreshed
  # once, at the end.
  class AddToShopping
    include Dry::Monads[:result, :do]

    # added: the articles created or brought back; already: the names of those that were there; refused: the names
    # the list would not take.
    Outcome = Data.define(:added, :already, :refused)

    # ingredient_indexes: the positions in Recipe#ingredient_lines; unknown ones and repeats are ignored.
    def call(household:, user:, recipe:, servings:, ingredient_indexes:)
      lines = recipe.parsed_ingredient_lines
      indexes = ingredient_indexes.uniq.select { |index| index.between?(0, lines.size - 1) }.sort
      return Failure[:nothing_selected] if indexes.empty?

      ratio = Rational(servings, recipe.servings)
      outcome = ShoppingItem.transaction { add_all(household, user, indexes.map { |index| lines.fetch(index) }, ratio) }
      yield Shopping::RefreshList.new.call(household:) if outcome.added.any?

      Success(outcome)
    end

    private

    # The articles of the list that match are locked while the others are added: a member adding the same one at the
    # same moment waits for the end, then finds it in the list.
    def add_all(household, user, lines, ratio)
      listed_keys = household.shopping_items.listed.where(key: lines.map(&:key)).lock.pluck(:key)
      added = []
      already = []
      refused = []

      lines.each do |line|
        if listed_keys.include?(line.key)
          already << line.name
        else
          item = add(household, user, line, ratio)
          item ? added << item : refused << line.name
          listed_keys << line.key
        end
      end

      Outcome.new(added:, already:, refused:)
    end

    def add(household, user, line, ratio)
      scaled = line.scaled(ratio)
      entry = Shopping::Entry.new(line.name, scaled.quantity_text)
      result = Shopping::AddItem.new.call(household:, user:, entry:, refresh: false)
      result.success? ? result.value! : nil
    end
  end
end
