require "rails_helper"

RSpec.describe Shopping::RestoreCleared do
  let(:household) { create(:household) }

  it "puts the cleared articles back in the basket, only those of the household still cleared" do
    bread = create(:shopping_item, :cleared, household:)
    typed_again = create(:shopping_item, household:)
    elsewhere = create(:shopping_item, :cleared)

    result = nil
    expect { result = described_class.new.call(household:, ids: [ bread.id, typed_again.id, elsewhere.id ]) }
      .to refresh_the_list_of(household)

    expect(result.value!).to eq(1)
    expect(bread.reload).to have_attributes(cleared_at: nil, checked_at: be_present)
    expect(elsewhere.reload.cleared_at).to be_present
  end

  it "fails when nothing comes back" do
    result = nil
    expect { result = described_class.new.call(household:, ids: []) }.not_to refresh_the_list_of(household)
    expect(result).to be_failure
  end
end
