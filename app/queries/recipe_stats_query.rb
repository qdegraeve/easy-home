# The recipes with what the household thinks of them, read by the list and the idea of the evening: the average of the
# opinions (nil without any), how many members love it, how many notes, and the day it was last cooked (nil if never).
# Subqueries, so that the relation stays composable (where, order) and loads in one query.
#
#   RecipeStatsQuery.new(policy_scope(Recipe).where(household:)).call
class RecipeStatsQuery
  AVERAGE_RATING = "(SELECT AVG(value) FROM recipe_ratings WHERE recipe_ratings.recipe_id = recipes.id)".freeze
  LOVED_COUNT = "(SELECT COUNT(*) FROM recipe_ratings WHERE recipe_ratings.recipe_id = recipes.id AND value = 2)".freeze
  NOTES_COUNT = "(SELECT COUNT(*) FROM comments WHERE comments.subject_type = 'Recipe' " \
                "AND comments.subject_id = recipes.id)".freeze
  LAST_COOKED_ON = "(SELECT MAX(cooked_on) FROM recipe_cookings WHERE recipe_cookings.recipe_id = recipes.id)".freeze

  def initialize(recipes)
    @recipes = recipes
  end

  def call
    @recipes.select(
      "recipes.*",
      "#{AVERAGE_RATING} AS average_rating",
      "#{LOVED_COUNT} AS loved_count",
      "#{NOTES_COUNT} AS notes_count",
      "#{LAST_COOKED_ON} AS last_cooked_on"
    )
  end
end
