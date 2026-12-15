require "rails_helper"

RSpec.describe RecipeCooking do
  it "needs a day" do
    expect(build(:recipe_cooking, cooked_on: nil)).not_to be_valid
  end

  it "adds nothing when the same member marks it twice the same day, in the database" do
    existing = create(:recipe_cooking)

    expect { create(:recipe_cooking, recipe: existing.recipe, cooked_by: existing.cooked_by) }
      .to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "allows another member, or another day" do
    existing = create(:recipe_cooking)

    expect(create(:recipe_cooking, recipe: existing.recipe)).to be_persisted
    expect(create(:recipe_cooking, recipe: existing.recipe, cooked_by: existing.cooked_by, cooked_on: 1.day.ago))
      .to be_persisted
  end

  it "keeps its day once the account is gone" do
    cooking = create(:recipe_cooking)

    cooking.cooked_by.delete

    expect(cooking.reload).to have_attributes(cooked_by: nil, cooked_on: Time.zone.today)
  end
end
