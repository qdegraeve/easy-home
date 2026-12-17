module Recipes
  # The plain text of a recipe, to send to someone who does not have Easy Home (docs/conception/cuisine.md, § 8): the
  # name and the number of people, the ingredients one per line (quantities recomputed for those people, as on the
  # sheet), the numbered steps (unchanged), what is good to know, the notes of the household with the first name of
  # their author, and the source. Plain text: nothing is escaped here, whoever shows it does.
  class ShareText
    # ingredient_lines: Recipes::IngredientLine objects; step_lines: strings; notes: [first name, text] pairs, in the
    # order to write them; good_to_know: the text of "À savoir" (nil for none); source: the name of the source as typed,
    # source_url: its link.
    def initialize(
      name:,
      servings:,
      base_servings:,
      ingredient_lines:,
      step_lines:,
      good_to_know:,
      notes:,
      source:,
      source_url:
    )
      @name = name
      @servings = servings
      @base_servings = base_servings
      @ingredient_lines = ingredient_lines
      @step_lines = step_lines
      @good_to_know = good_to_know
      @notes = notes
      @source = source
      @source_url = source_url
    end

    def call
      [ heading, ingredients_block, steps_block, good_to_know_block, notes_block, source_block ].compact.join("\n\n")
    end

    private

    def heading
      "#{@name} (#{I18n.t('recipes.show.servings', count: @servings)})"
    end

    def ingredients_block
      return if @ingredient_lines.empty?

      ratio = Rational(@servings, @base_servings)
      lines = @ingredient_lines.map { |line| "- #{line.scaled(ratio)}" }
      [ I18n.t("recipes.share_text.ingredients"), *lines ].join("\n")
    end

    def steps_block
      return if @step_lines.empty?

      lines = @step_lines.each_with_index.map { |step, index| "#{index + 1}. #{step}" }
      [ I18n.t("recipes.share_text.steps"), *lines ].join("\n")
    end

    def good_to_know_block
      return if @good_to_know.blank?

      [ I18n.t("recipes.share_text.good_to_know"), @good_to_know.strip ].join("\n")
    end

    def notes_block
      return if @notes.empty?

      lines = @notes.map { |author, body| "- #{author} : #{body.squish}" }
      [ I18n.t("recipes.share_text.notes"), *lines ].join("\n")
    end

    def source_block
      lines = [ (I18n.t("recipes.share_text.source", source: @source) if @source), @source_url ].compact
      lines.join("\n") if lines.any?
    end
  end
end
