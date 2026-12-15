require "rails_helper"

RSpec.describe RecipeRating do
  it "knows the three opinions" do
    expect(build(:recipe_rating, value: 0)).to be_valid
    expect(build(:recipe_rating, value: 2)).to be_valid
    expect(build(:recipe_rating, value: 3)).not_to be_valid
    expect(build(:recipe_rating, value: nil)).not_to be_valid
  end

  it "keeps one opinion per recipe and account, in the database" do
    existing = create(:recipe_rating)

    expect { create(:recipe_rating, recipe: existing.recipe, user: existing.user) }
      .to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "goes with the account (ADR 0019: nobody is left to show it as theirs)" do
    rating = create(:recipe_rating)

    rating.user.delete

    expect(described_class.exists?(rating.id)).to be(false)
  end
end
