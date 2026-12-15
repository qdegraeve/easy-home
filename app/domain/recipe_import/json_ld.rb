module RecipeImport
  # The schema.org Recipe a page describes in its JSON-LD (<script type="application/ld+json">), as the Hash the site
  # wrote; nil when there is none. The Recipe can be the root, one of an array, or inside a "@graph", and its "@type" a
  # string or an array. What is read is bounded (scripts, size, depth, nodes), whatever the page holds.
  module JsonLd
    MAX_SCRIPTS = 20
    MAX_SCRIPT_SIZE = 500_000
    MAX_DEPTH = 20
    MAX_NODES = 2_000
    MAX_GRAPH_DEPTH = 4
    TYPE_NAME = "Recipe".freeze

    def self.recipe_from(html)
      recipes = scripts(html).flat_map { |script| recipes_in(script) }
      recipes.find { |recipe| content?(recipe) } || recipes.first
    end

    def self.scripts(html)
      document = Nokogiri::HTML5.parse(html.to_s)
      document
        .css("script[type]")
        .select { |script| script["type"].to_s.strip.casecmp?("application/ld+json") }
        .first(MAX_SCRIPTS)
        .filter_map { |script| script.text if script.text.size <= MAX_SCRIPT_SIZE }
    rescue ArgumentError
      # Nokogiri refuses a tree that is too deep to parse.
      []
    end

    def self.recipes_in(script)
      budget = [ MAX_NODES ]
      find_recipes(JSON.parse(script, max_nesting: MAX_DEPTH), 0, budget)
    rescue JSON::ParserError, JSON::NestingError
      []
    end

    def self.find_recipes(node, depth, budget)
      budget[0] -= 1
      return [] if depth > MAX_GRAPH_DEPTH || budget[0].negative?

      case node
      when Array
        node.flat_map { |child| find_recipes(child, depth + 1, budget) }
      when Hash
        recipe?(node) ? [ node ] : find_recipes(node["@graph"], depth + 1, budget)
      else
        []
      end
    end

    # "Recipe", "https://schema.org/Recipe", "schema:Recipe", or several types among which it is.
    def self.recipe?(node)
      Array(node["@type"]).any? { |type| type.is_a?(String) && type.split(/[\/:#]/).last == TYPE_NAME }
    end

    def self.content?(recipe)
      recipe["recipeIngredient"].present? || recipe["recipeInstructions"].present?
    end

    private_class_method :scripts, :recipes_in, :find_recipes, :recipe?, :content?
  end
end
