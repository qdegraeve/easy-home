# The ideas of the evening ("Qu'est-ce qu'on mange ce soir ?"): the starters and main courses the household has cooked
# at least once and likes (an average opinion of "On aime" or more: a recipe without any opinion is no candidate), the
# one cooked the longest ago first, and by id on a tie, so that the order never changes from one load to the next.
# Over the recipes of several households (ADR 0033), those of the preferred household come first.
#
#   RecipeIdeasQuery.new(policy_scope(Recipe).where(household:)).call # the candidates, with their stats
#   RecipeIdeasQuery.new(recipes, preferred_household: household).idea(2) # the third, round and round; nil without any
class RecipeIdeasQuery
  COURSES = [ "starter", "main" ].freeze
  MINIMUM_AVERAGE = RecipeRating::VALUES.key("like")

  def initialize(recipes, preferred_household: nil)
    @recipes = recipes
    @preferred_household = preferred_household
  end

  def call
    RecipeStatsQuery.new(@recipes).call
      .where(course: COURSES)
      .where("#{RecipeStatsQuery::LAST_COOKED_ON} IS NOT NULL")
      .where("#{RecipeStatsQuery::AVERAGE_RATING} >= ?", MINIMUM_AVERAGE)
      .order(*preferred_first, Arel.sql("#{RecipeStatsQuery::LAST_COOKED_ON} ASC"), :id)
  end

  # "Une autre idée" asks for the next position: after the last, the first again.
  def idea(position)
    ideas = call.to_a
    ideas[position % ideas.size] if ideas.any?
  end

  private

  # The order terms putting the recipes of the preferred household first; none without a preferred household.
  def preferred_first
    return [] unless @preferred_household

    sql = ActiveRecord::Base.sanitize_sql_array(
      [ "CASE WHEN recipes.household_id = ? THEN 0 ELSE 1 END", @preferred_household.id ]
    )
    [ Arel.sql(sql) ]
  end
end
