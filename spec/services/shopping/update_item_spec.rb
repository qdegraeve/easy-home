require "rails_helper"

RSpec.describe Shopping::UpdateItem do
  let(:household) { create(:household) }
  let(:item) { create(:shopping_item, household:, name: "Lait") }

  it "changes the name and the quantity" do
    result = nil
    expect { result = described_class.new.call(item:, params: { name: "Lait d'avoine", quantity: "500 g" }) }
      .to refresh_the_list_of(household)

    expect(result.value!.reload).to have_attributes(name: "Lait d'avoine", key: "lait d'avoine", quantity: "500 g")
  end

  it "refuses the name of another article of the list" do
    create(:shopping_item, household:, name: "Beurre")

    result = nil
    expect { result = described_class.new.call(item:, params: { name: "beurre" }) }
      .not_to refresh_the_list_of(household)

    expect(result.failure).to match([ :invalid, item ])
    expect(item.errors.full_messages).to eq([ "Cet article est déjà dans la liste" ])
    expect(item.reload.name).to eq("Lait")
  end

  it "takes the name of an article cleared earlier, which only waited for Annuler" do
    cleared = create(:shopping_item, :cleared, household:, name: "Beurre")

    expect(described_class.new.call(item:, params: { name: "Beurre" })).to be_success
    expect(ShoppingItem.exists?(cleared.id)).to be(false)
  end
end
