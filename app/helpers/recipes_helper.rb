# What the list and the sheet of a recipe say about it (ADR 0031).
module RecipesHelper
  # Whether the account has more than one kitchen: only then do the recipes say their household (ADR 0033).
  def several_kitchens?
    return @several_kitchens if defined?(@several_kitchens)

    @several_kitchens = RecipePolicy::Scope.new(Current.user, Recipe).households.many?
  end

  # The household of a recipe, as a tag; nothing for an account with a single kitchen.
  def recipe_household_tag(recipe)
    return unless several_kitchens?

    render(
      Ui::HouseholdTagComponent.new(
        name: recipe.household.name,
        active: recipe.household_id == current_household.id
      )
    )
  end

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

  # "Transcrite : 8 ingrédients, 10 étapes, 4 infos dans À savoir. Vérifie, puis ajoute la recette." above the form of a
  # new recipe that was just filled.
  def recipe_transcription_summary(transcription)
    origin_key = transcription.origin == :link ? "read_from_site" : "transcribed"
    counts = [
      t("recipes.transcriptions.create.ingredients", count: transcription.ingredient_lines.size),
      t("recipes.transcriptions.create.steps", count: transcription.step_lines.size)
    ]
    if transcription.good_to_know_count.positive?
      counts << t("recipes.transcriptions.create.good_to_know", count: transcription.good_to_know_count)
    end

    t(
      "recipes.transcriptions.create.summary",
      origin: t("recipes.transcriptions.create.#{origin_key}"),
      counts: counts.join(", ")
    )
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

  # "Faite le 2 déc." / "Jamais faite", under the name on the sheet.
  def recipe_cooked_text(recipe)
    day = recipe.last_cooked_on
    day ? t("recipes.show.cooked_on", date: l(day, format: :day_month)) : t("recipes.show.never_cooked")
  end

  # "3 fois, la dernière le 2 décembre" / "Jamais encore", in the Notes tab.
  def recipe_cooked_history(cookings_count, last_cooked_on)
    return t("recipes.notes.never_cooked_yet") unless last_cooked_on

    t("recipes.notes.cooked_times", count: cookings_count, date: l(last_cooked_on, format: :long_day_month))
  end

  # The opinion of someone as the household line says it: "On adore", "On aime", "Bof", or "Pas encore goûtée".
  def recipe_opinion_text(value)
    return t("recipes.notes.not_tasted") if value.nil?

    t("recipes.notes.opinions.#{RecipeRating::VALUES.fetch(value)}")
  end

  # What the search of the list looks into, accents and case aside (recipe_list_controller.js): the name and the
  # ingredients.
  def recipe_search_text(recipe)
    HistoryHelper.searchable([ recipe.name, recipe.ingredients ].compact.join(" "))
  end

  # "2 adorent", "1 adore", and "3 notes" under the name in the list; nil when there is neither.
  def recipe_card_stats(recipe)
    loved = t("recipes.card.loved", count: recipe.loved_count) if recipe.loved_count.positive?
    notes = t("recipes.card.notes", count: recipe.notes_count) if recipe.notes_count.positive?
    [ loved, notes ].compact.join(", ").presence
  end

  # "2 membres l'adorent, pas faite depuis 3 semaines." under the idea of the evening.
  def recipe_idea_reason(recipe)
    opinion = if recipe.loved_count.positive?
      t("recipes.idea.loved", count: recipe.loved_count)
    else
      t("recipes.idea.liked")
    end
    weeks = (Time.zone.today - recipe.last_cooked_on).to_i / 7
    since = weeks.zero? ? t("recipes.idea.under_a_week") : t("recipes.idea.weeks", count: weeks)
    t("recipes.idea.reason", opinion:, since:)
  end
end
