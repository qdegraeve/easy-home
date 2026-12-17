module Recipes
  # "Ajouter aux courses" from the sheet of a recipe (docs/conception/cuisine.md, § 5): the ingredients chosen, for
  # the number of people wanted, go to the shopping list of the household. Unlike Shopping::AddItem alone, an article
  # already in the list (to buy or in the basket) is never modified: not unchecked, not changed, not added up, even
  # when another member adds it at the very same moment (it is then reported as already there). The others are added
  # with their name and their recomputed quantity as they are (a built Shopping::Entry); a cleared one comes back as
  # new. One refused (name too long) is reported and the others are added. The list is refreshed once, at the end.
  # Two lines of the recipe for the same article ("50 g de beurre", "10 g de beurre"): the first one counts, the
  # second is left aside without a word.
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

    def add_all(household, user, lines, ratio)
      handled_keys = Set.new
      added = []
      already = []
      refused = []

      lines.each do |line|
        next unless handled_keys.add?(line.key)

        # A savepoint per ingredient: a failure of the database for one never aborts the others.
        ShoppingItem.transaction(requires_new: true) do
          result = add(household, user, line, ratio)
          case result.failure&.first
          when nil then added << result.value!
          when :exists then already << line.name
          else refused << line.name
          end
        end
      end

      Outcome.new(added:, already:, refused:)
    end

    def add(household, user, line, ratio)
      entry = Shopping::Entry.new(line.name, line.scaled(ratio).quantity_text)
      Shopping::AddItem.new.call(household:, user:, entry:, refresh: false, overwrite: false)
    end
  end
end
