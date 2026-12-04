require "rails_helper"

RSpec.describe ShoppingItem do
  it "keeps the key in step with the name" do
    item = build(:shopping_item, name: "  Crème   fraîche ")

    expect(item.name).to eq("Crème fraîche")
    expect(item.key).to eq("creme fraiche")
  end

  it "holds an article only once per household" do
    item = create(:shopping_item, name: "Œufs")

    expect(build(:shopping_item, household: item.household, name: "oeufs")).to be_invalid
    expect(build(:shopping_item, name: "oeufs")).to be_valid
  end
  it "is bought in a store of its own household only" do
    item = build(:shopping_item, store: create(:store))

    expect(item).to be_invalid
    expect(build(:shopping_item, household: item.store.household, store: item.store)).to be_valid
  end
end
