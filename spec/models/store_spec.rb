require "rails_helper"

RSpec.describe Store do
  it "names a store once per household, whatever the case" do
    store = create(:store, name: " Leclerc ")

    expect(store.name).to eq("Leclerc")
    expect(build(:store, household: store.household, name: "leclerc")).to be_invalid
    expect(build(:store, name: "leclerc")).to be_valid
  end

  it "leaves its articles in the list, N'importe où, when deleted" do
    store = create(:store)
    item = create(:shopping_item, household: store.household, store:)

    store.destroy!

    expect(item.reload.store).to be_nil
  end
end
