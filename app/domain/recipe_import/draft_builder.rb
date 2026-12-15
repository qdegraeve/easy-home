module RecipeImport
  # Maps the schema.org Recipe found by JsonLd to a Draft. Everything is plain text and within the limits of Recipe;
  # nothing here is saved. nil when the recipe has neither ingredients nor steps: the site does not describe it.
  module DraftBuilder
    DEFAULT_SERVINGS = 4
    DEFAULT_COURSE = "main".freeze
    MAX_LINES = 300
    MAX_SECTION_DEPTH = 3
    STEP_NUMBER = /\A(?:étape\s*)?\d{1,2}\s*(?:[.):]|-)\s+/i

    # Words of a category => course; the first element of the category that says one wins.
    COURSE_WORDS = [
      [ "dessert", [ "dessert", "sweet", "patisserie", "gateau" ] ],
      [ "apero", [ "apero", "aperitif", "tapas", "cocktail" ] ],
      [ "snack", [ "gouter", "snack" ] ],
      [ "starter", [ "entree", "starter", "appetizer", "antipasti" ] ]
    ].freeze

    # url: the address of the page that was read, kept as the source.
    def self.call(recipe, url:)
      return unless recipe.is_a?(Hash)

      ingredients = ingredient_lines(recipe)
      steps = step_lines(recipe["recipeInstructions"], 0)
      return if ingredients.empty? && steps.empty?

      clamped = []
      attributes = {
        name: fit_line(PlainText.line(recipe["name"]), Recipe::NAME_MAX, :name, clamped),
        course: course(recipe["recipeCategory"]),
        prep_minutes: minutes(recipe["prepTime"], :prep_minutes, clamped),
        cook_minutes: minutes(cooking_duration(recipe), :cook_minutes, clamped),
        servings: servings(recipe["recipeYield"], clamped),
        ingredients: fit_lines(ingredients, Recipe::INGREDIENTS_MAX, :ingredients, clamped),
        steps: fit_lines(steps, Recipe::STEPS_MAX, :steps, clamped),
        source: fit_line(host(url), Recipe::SOURCE_MAX, :source, clamped),
        source_url: source_url(url, clamped)
      }
      Draft.new(attributes:, clamped: clamped.uniq)
    end

    def self.ingredient_lines(recipe)
      list = recipe["recipeIngredient"].presence || recipe["ingredients"]
      Array.wrap(list).first(MAX_LINES).flat_map { |entry| PlainText.text(entry).lines.map(&:strip) }.compact_blank
    end

    # A text (one step a line), a list of texts or of HowToStep, sections (HowToSection, ItemList) holding steps.
    def self.step_lines(node, depth)
      return [] if depth > MAX_SECTION_DEPTH

      case node
      when String
        PlainText.text(node).lines.filter_map { |line| clean_step(line) }
      when Array
        node.first(MAX_LINES).flat_map { |child| step_lines(child, depth) }
      when Hash
        return step_lines(node["itemListElement"], depth + 1) if node.key?("itemListElement")
        # An ItemList of ListItem: the step is the item.
        return step_lines(node["item"], depth + 1) if node.key?("item")

        [ clean_step(PlainText.line(node["text"].presence || node["name"])) ].compact
      else
        []
      end
    end

    def self.clean_step(line)
      line.strip.sub(STEP_NUMBER, "").presence
    end

    def self.course(category)
      Array.wrap(category).each do |entry|
        words = I18n.transliterate(PlainText.line(entry)).downcase
        COURSE_WORDS.each do |course, keywords|
          return course if keywords.any? { |keyword| words.include?(keyword) }
        end
      end

      DEFAULT_COURSE
    end

    # The cooking as written, else the total time when the site gives neither part.
    def self.cooking_duration(recipe)
      return recipe["cookTime"] if recipe["cookTime"].present? || recipe["prepTime"].present?

      recipe["totalTime"]
    end

    def self.minutes(value, key, clamped)
      total = IsoDuration.minutes(value)
      return 0 unless total

      clamp(total, 0..Recipe::MINUTES_MAX, key, clamped)
    end

    # "4", 4, "4 personnes", "6-8 portions", ["8", "8 slices"], "Makes 12 cookies": the first number in it.
    def self.servings(value, clamped)
      text = Array.wrap(value).filter_map { |entry| PlainText.line(entry.to_s).presence }.join(" ")
      number = text[/\d+/].to_i
      return DEFAULT_SERVINGS if number.zero?

      clamp(number, Recipe::SERVINGS_RANGE, :servings, clamped)
    end

    def self.clamp(number, range, key, clamped)
      return number if range.cover?(number)

      clamped << key
      number.clamp(range.min, range.max)
    end

    def self.fit_line(text, limit, key, clamped)
      return text if text.length <= limit

      clamped << key
      text.first(limit).strip
    end

    # Whole lines, as many as the limit takes (the text is the lines joined by a line break).
    def self.fit_lines(lines, limit, key, clamped)
      kept = []
      size = 0
      lines.each do |line|
        size += line.length + (kept.empty? ? 0 : 1)
        break if size > limit

        kept << line
      end
      if kept.size < lines.size
        clamped << key
        kept = [ lines.first.first(limit) ] if kept.empty?
      end

      kept.join("\n")
    end

    def self.host(url)
      URI.parse(url).host.to_s.delete_prefix("www.")
    rescue URI::InvalidURIError
      ""
    end

    def self.source_url(url, clamped)
      return url if url.length <= Recipe::SOURCE_URL_MAX

      clamped << :source_url
      ""
    end

    private_class_method(
      :ingredient_lines,
      :step_lines,
      :clean_step,
      :course,
      :cooking_duration,
      :minutes,
      :servings,
      :clamp,
      :fit_line,
      :fit_lines,
      :host,
      :source_url
    )
  end
end
