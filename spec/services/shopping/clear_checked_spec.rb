require "rails_helper"

RSpec.describe Shopping::ClearChecked do
  let(:household) { create(:household) }

  it "takes the basket out of the list, for good once the next one is cleared" do
    earlier = create(:shopping_item, :cleared, household:)
    bread = create(:shopping_item, :checked, household:)
    milk = create(:shopping_item, household:)
    other_household = create(:shopping_item, :checked)

    result = nil
    expect { result = described_class.new.call(household:) }.to refresh_the_list_of(household)

    expect(result.value!).to eq([ bread.id ])
    expect(household.shopping_items.listed).to eq([ milk ])
    expect(household.shopping_items.cleared).to eq([ bread ])
    expect(ShoppingItem.exists?(earlier.id)).to be(false)
    expect(other_household.reload.cleared_at).to be_nil
  end

  it "clears once on a double tap: the second one keeps what the first cleared, for Annuler" do
    bread = create(:shopping_item, :checked, household:)

    described_class.new.call(household:)

    expect(described_class.new.call(household:)).to be_failure
    expect(bread.reload.cleared_at).to be_present
  end

  it "fails when nothing is checked, and keeps what was cleared before" do
    earlier = create(:shopping_item, :cleared, household:)
    create(:shopping_item, household:)

    result = nil
    expect { result = described_class.new.call(household:) }.not_to refresh_the_list_of(household)
    expect(result.failure).to eq([ :nothing_checked ])
    expect(earlier.reload.cleared_at).to be_present
  end
end
