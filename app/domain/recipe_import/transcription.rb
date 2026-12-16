module RecipeImport
  # What the form of a new recipe is filled with, and what to tell about it: the attributes of a Recipe (name, servings,
  # ingredients, steps, good_to_know, and for a page course, times, source and link), the ones that had to be cut to
  # the limits of the model (keys of those attributes), how many pieces of information went to "À savoir", and where it
  # comes from (:text pasted, :link a page read).
  class Transcription < Data.define(:attributes, :clamped, :good_to_know_count, :origin)
    # Two ingredients in a line: "1 sachet de sucre vanillé et 1 c. à café de cannelle" is not one article to buy.
    TWO_INGREDIENTS = /
      \set\s+(?:si\ tu\ veux\s+)?(?:\d+|une?)\s+(?:c\.|cuill|g\b|kg|ml|cl|l\b|pincée|sachet|gousse|branche)
    /ix

    def self.from_draft(draft)
      new(attributes: draft.attributes, clamped: draft.clamped, good_to_know_count: 0, origin: :link)
    end

    def ingredient_lines
      lines_of(:ingredients)
    end

    def step_lines
      lines_of(:steps)
    end

    def name_missing?
      attributes[:name].blank?
    end

    def double_ingredient_lines
      ingredient_lines.grep(TWO_INGREDIENTS)
    end

    private

    def lines_of(key)
      attributes[key].to_s.lines.map(&:strip).compact_blank
    end
  end
end
