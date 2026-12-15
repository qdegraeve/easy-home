require "rails_helper"

RSpec.describe RecipeStatsQuery do
  let(:household) { create(:household) }

  it "adds the average opinion, the members who love it, the notes and the last day cooked, in one query" do
    recipe = create(:recipe, household:)
    create(:recipe_rating, recipe:, value: 2)
    create(:recipe_rating, recipe:, value: 1)
    create(:recipe_rating, recipe:, value: 2)
    create(:comment, subject: recipe)
    create(:comment, subject: recipe)
    create(:recipe_cooking, recipe:, cooked_on: Date.new(2026, 12, 1))
    create(:recipe_cooking, recipe:, cooked_on: Date.new(2026, 12, 9))

    loaded = described_class.new(household.recipes).call.sole

    expect(loaded).to have_attributes(loved_count: 2, notes_count: 2, last_cooked_on: Date.new(2026, 12, 9))
    expect(loaded.average_rating.to_f).to be_within(0.001).of(5 / 3.0)
  end

  it "leaves a recipe nobody judged, noted or cooked at nil and zero" do
    create(:recipe, household:)

    loaded = described_class.new(household.recipes).call.sole

    expect(loaded).to have_attributes(average_rating: nil, loved_count: 0, notes_count: 0, last_cooked_on: nil)
  end

  it "counts the notes of the recipe only, not those of a plant with the same id" do
    recipe = create(:recipe, household:)
    create(:comment, plant: create(:plant, household:, id: recipe.id))

    expect(described_class.new(household.recipes).call.sole.notes_count).to eq(0)
  end
end
