require "rails_helper"

RSpec.describe Recipe do
  include ActiveSupport::Testing::TimeHelpers

  describe "defaults" do
    it "is an easy main course for four" do
      expect(described_class.new).to have_attributes(
        course: "main",
        difficulty: "easy",
        prep_minutes: 0,
        cook_minutes: 0,
        servings: 4,
        vegetarian: false
      )
    end
  end

  describe "validations" do
    it "needs a name of at most 100 characters" do
      expect(build(:recipe, name: "")).not_to be_valid
      expect(build(:recipe, name: "a" * 101)).not_to be_valid
      expect(build(:recipe, name: "a" * 100)).to be_valid
    end

    it "knows its courses and difficulties" do
      expect(build(:recipe, course: "brunch")).not_to be_valid
      expect(build(:recipe, difficulty: "insane")).not_to be_valid
      expect(build(:recipe, course: "apero", difficulty: "hard")).to be_valid
    end

    it "keeps the times between 0 and 1 440 minutes and the servings between 1 and 50" do
      expect(build(:recipe, prep_minutes: -1)).not_to be_valid
      expect(build(:recipe, cook_minutes: 1_441)).not_to be_valid
      expect(build(:recipe, cook_minutes: 1_440)).to be_valid
      expect(build(:recipe, servings: 0)).not_to be_valid
      expect(build(:recipe, servings: 51)).not_to be_valid
      expect(build(:recipe, servings: 50)).to be_valid
    end

    it "limits the texts" do
      expect(build(:recipe, ingredients: "a" * 5_001)).not_to be_valid
      expect(build(:recipe, steps: "a" * 10_001)).not_to be_valid
      expect(build(:recipe, source: "a" * 301)).not_to be_valid
    end

    it "accepts a http or https source link only" do
      expect(build(:recipe, source_url: "https://example.com/tarte")).to be_valid
      expect(build(:recipe, source_url: "http://example.com")).to be_valid
      expect(build(:recipe, source_url: nil)).to be_valid
      [ "javascript:alert(1)", "ftp://example.com", "data:text/html,x", "//example.com", "example.com", "https://" ]
        .each do |url|
          recipe = build(:recipe, source_url: url)

          expect(recipe).not_to be_valid, url
          expect(recipe.errors[:source_url]).to eq([ "doit commencer par http:// ou https://" ])
        end
    end

    it "limits the length of the source link" do
      expect(build(:recipe, source_url: "https://example.com/#{'a' * 500}")).not_to be_valid
    end
  end

  describe "normalization" do
    it "strips the texts and keeps a blank one as nothing" do
      recipe = build(:recipe, name: "  Tarte  ", ingredients: " \n ", steps: "  Cuire  ", source: "", source_url: " ")

      expect(recipe).to have_attributes(name: "Tarte", ingredients: nil, steps: "Cuire", source: nil, source_url: nil)
    end
  end

  describe "times" do
    it "take a blank or missing time for zero" do
      expect(build(:recipe, prep_minutes: nil, cook_minutes: "")).to be_valid.and have_attributes(
        prep_minutes: 0,
        cook_minutes: 0
      )
    end
  end

  describe "#total_minutes" do
    it "adds the preparation and the cooking" do
      expect(build(:recipe, prep_minutes: 15, cook_minutes: 40).total_minutes).to eq(55)
    end
  end

  describe "#ingredient_lines and #step_lines" do
    it "gives the non-blank lines, stripped" do
      recipe = build(:recipe, ingredients: "400 g de riz\n\n  2 oignons \r\n", steps: nil)

      expect(recipe.ingredient_lines).to eq([ "400 g de riz", "2 oignons" ])
      expect(recipe.step_lines).to eq([])
    end
  end

  describe "#parsed_ingredient_lines" do
    it "reads each non-blank line, in the same order as #ingredient_lines" do
      recipe = build(:recipe, ingredients: "400 g de riz\n\nsel, poivre")

      lines = recipe.parsed_ingredient_lines

      expect(lines.map(&:text)).to eq(recipe.ingredient_lines)
      expect(lines.map(&:scalable?)).to eq([ true, false ])
    end
  end

  describe "#servings_from" do
    it "keeps a whole number between 1 and 50, and falls back on the servings of the recipe" do
      recipe = build(:recipe, servings: 4)

      expect([ "6", 6, "0", "1", "50", "51", "99999999999999999999" ].map { |value| recipe.servings_from(value) })
        .to eq([ 6, 6, 1, 1, 50, 50, 50 ])
      expect([ nil, "", "abc", "-2", "2.5", "3 " ].map { |value| recipe.servings_from(value) }).to eq([ 4 ] * 6)
    end
  end

  describe "deletion" do
    it "goes with its household and leaves its author when the account goes" do
      recipe = create(:recipe, created_by: create(:user))

      recipe.created_by.destroy!

      expect(recipe.reload.created_by).to be_nil
      expect { recipe.household.destroy! }.to change(described_class, :count).by(-1)
    end
  end

  describe "notes, opinions and cookings" do
    it "takes its notes, opinions and cookings with it" do
      recipe = create(:recipe)
      create(:comment, subject: recipe, plant: nil)
      create(:recipe_rating, recipe:)
      create(:recipe_cooking, recipe:)

      expect { recipe.destroy! }
        .to change(Comment, :count).by(-1)
        .and change(RecipeRating, :count).by(-1)
        .and change(RecipeCooking, :count).by(-1)
    end

    it "is never archived, so its notes are always open" do
      expect(build(:recipe).archived?).to be(false)
    end

    it "gives its notes newest first" do
      recipe = create(:recipe)
      older = create(:comment, subject: recipe, plant: nil, created_at: 2.days.ago)
      newer = create(:comment, subject: recipe, plant: nil, created_at: 1.day.ago)

      expect(recipe.comments).to eq([ newer, older ])
    end
  end

  describe "#last_cooked_on" do
    it "is the latest day it was cooked, nil if never" do
      recipe = create(:recipe)
      expect(recipe.last_cooked_on).to be_nil

      create(:recipe_cooking, recipe:, cooked_on: Date.new(2026, 12, 2))
      create(:recipe_cooking, recipe:, cooked_on: Date.new(2026, 11, 20))

      expect(recipe.last_cooked_on).to eq(Date.new(2026, 12, 2))
    end
  end

  describe "#mark_cooked_by!" do
    it "notes today once for a member, however many times" do
      recipe = create(:recipe)
      user = create(:user)

      travel_to(Time.zone.local(2026, 12, 15, 12)) do
        2.times { recipe.mark_cooked_by!(user) }
      end

      expect(recipe.cookings.pluck(:cooked_by_id, :cooked_on)).to eq([ [ user.id, Date.new(2026, 12, 15) ] ])
    end
  end
end
