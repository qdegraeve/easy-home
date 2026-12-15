# What the list and the sheet of a recipe say about it (ADR 0031).
module RecipesHelper
  # "55 min", "1 h", "1 h 05"; nil for no time at all.
  def recipe_duration(minutes)
    return if minutes.to_i <= 0
    return t("recipes.duration.minutes", count: minutes) if minutes < 60

    hours, rest = minutes.divmod(60)
    rest.zero? ? t("recipes.duration.hours", hours:) : t("recipes.duration.hours_minutes", hours:, minutes: rest)
  end

  # "55 min, facile" under the name in the list.
  def recipe_summary(recipe)
    difficulty = t("recipes.difficulties.#{recipe.difficulty}").downcase
    [ recipe_duration(recipe.total_minutes), difficulty ].compact.join(", ")
  end

  # "Plat, de Camille"; "Plat" when its author's account is gone.
  def recipe_byline(recipe)
    course = t("recipes.courses.#{recipe.course}")
    return course unless recipe.created_by

    t("recipes.show.byline", course:, name: recipe.created_by.display_name)
  end

  # The "Infos" of the sheet: [ label, value ] for each line.
  def recipe_facts(recipe)
    [
      [ Recipe.human_attribute_name(:course), t("recipes.courses.#{recipe.course}") ],
      [ Recipe.human_attribute_name(:difficulty), t("recipes.difficulties.#{recipe.difficulty}") ],
      [ Recipe.human_attribute_name(:prep_minutes), recipe_duration(recipe.prep_minutes) || t("recipes.show.none") ],
      [ Recipe.human_attribute_name(:cook_minutes), recipe_duration(recipe.cook_minutes) || t("recipes.show.none") ],
      [ Recipe.human_attribute_name(:servings), t("recipes.show.servings", count: recipe.servings) ],
      [ Recipe.human_attribute_name(:vegetarian), t(recipe.vegetarian ? "recipes.show.yes" : "recipes.show.no") ]
    ]
  end
end
