require "rails_helper"

RSpec.describe Recipes::RemoveFromShopping do
  let(:household) { create(:household) }

  it "takes out the articles still to buy, refreshing the list, and leaves the others" do
    to_buy = create(:shopping_item, household:, name: "Riz")
    bought = create(:shopping_item, :checked, household:, name: "Tomate")
    untouched = create(:shopping_item, household:, name: "Lait")
    elsewhere = create(:shopping_item, name: "Sel")

    result = nil
    expect { result = described_class.new.call(household:, ids: [ to_buy.id, bought.id, elsewhere.id ]) }
      .to refresh_the_list_of(household)

    expect(result.value!).to eq(1)
    expect(household.shopping_items.listed).to contain_exactly(bought, untouched)
    expect(elsewhere.reload).to be_persisted
  end

  it "does nothing without ids" do
    create(:shopping_item, household:)

    expect(described_class.new.call(household:, ids: nil).value!).to eq(0)
    expect(household.shopping_items.count).to eq(1)
  end
end
