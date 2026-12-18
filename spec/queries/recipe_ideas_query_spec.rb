require "rails_helper"

RSpec.describe RecipeIdeasQuery do
  let(:household) { create(:household) }
  let(:query) { described_class.new(household.recipes) }

  def cooked_recipe(name, on:, ratings: [ 1 ], **attributes)
    create(:recipe, household:, name:, **attributes).tap do |recipe|
      create(:recipe_cooking, recipe:, cooked_on: on)
      ratings.each { |value| create(:recipe_rating, recipe:, value:) }
    end
  end

  describe "#call" do
    it "keeps the starters and main courses cooked at least once that the household likes" do
      main = cooked_recipe("Rougail", on: 3.weeks.ago.to_date, course: "main")
      starter = cooked_recipe("Salade", on: 4.weeks.ago.to_date, course: "starter")
      cooked_recipe("Gâteau", on: 3.weeks.ago.to_date, course: "dessert")
      create(:recipe, household:, name: "Jamais faite")
      create(:recipe_rating, recipe: Recipe.find_by!(name: "Jamais faite"), value: 2)

      expect(query.call).to eq([ starter, main ])
    end

    it "needs an average of at least 'On aime': none, or below, is no candidate" do
      liked = cooked_recipe("Aimée", on: 1.week.ago.to_date, ratings: [ 1 ])
      mixed = cooked_recipe("Mitigée", on: 1.week.ago.to_date, ratings: [ 2, 0 ])
      cooked_recipe("Bof", on: 1.week.ago.to_date, ratings: [ 0 ])
      cooked_recipe("Sans avis", on: 1.week.ago.to_date, ratings: [])
      cooked_recipe("Presque", on: 1.week.ago.to_date, ratings: [ 1, 1, 0 ])

      expect(query.call).to contain_exactly(liked, mixed)
    end

    it "puts the one cooked the longest ago first, then by id on a tie" do
      recent = cooked_recipe("Récente", on: 2.days.ago.to_date)
      first_tie = cooked_recipe("Égalité A", on: 10.days.ago.to_date)
      second_tie = cooked_recipe("Égalité B", on: 10.days.ago.to_date)
      old = cooked_recipe("Ancienne", on: 2.months.ago.to_date)

      expect(query.call).to eq([ old, first_tie, second_tie, recent ])
    end

    it "goes by the last day a recipe was cooked" do
      sometimes = cooked_recipe("Souvent", on: 2.months.ago.to_date)
      create(:recipe_cooking, recipe: sometimes, cooked_on: 1.day.ago.to_date)
      once = cooked_recipe("Une fois", on: 1.month.ago.to_date)

      expect(query.call).to eq([ once, sometimes ])
    end

    it "puts the recipes of the preferred household first, each household by longest ago first" do
      other = create(:household)
      other_old = cooked_recipe("Autre ancienne", on: 3.months.ago.to_date, household: other)
      own_recent = cooked_recipe("Propre récente", on: 1.week.ago.to_date)
      own_old = cooked_recipe("Propre ancienne", on: 2.months.ago.to_date)
      recipes = Recipe.where(household: [ household, other ])

      expect(described_class.new(recipes, preferred_household: household).call)
        .to eq([ own_old, own_recent, other_old ])
      expect(described_class.new(recipes, preferred_household: other).call)
        .to eq([ other_old, own_old, own_recent ])
      expect(described_class.new(recipes).call).to eq([ other_old, own_old, own_recent ])
    end

    it "never reaches the recipes it is not given" do
      cooked_recipe("Voisine", on: 1.week.ago.to_date, household: create(:household))

      expect(query.call).to be_empty
    end
  end

  describe "#idea" do
    it "gives the candidate at that position, round and round" do
      first = cooked_recipe("Première", on: 3.weeks.ago.to_date)
      second = cooked_recipe("Deuxième", on: 2.weeks.ago.to_date)

      expect((0..4).map { |position| query.idea(position) }).to eq([ first, second, first, second, first ])
    end

    it "is nil without any candidate" do
      create(:recipe, household:)

      expect(query.idea(0)).to be_nil
    end
  end
end
