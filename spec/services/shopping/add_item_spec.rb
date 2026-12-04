require "rails_helper"

RSpec.describe Shopping::AddItem do
  let(:household) { create(:household) }
  let(:user) { create(:user) }
  let(:other) { create(:user) }

  def add(text, by: user)
    described_class.new.call(household:, user: by, text:)
  end

  it "adds the article typed, its count as the quantity, by its author" do
    item = add("3 avocats").value!

    expect(item).to have_attributes(name: "Avocats", quantity: "3", added_by: user, checked_at: nil)
  end

  it "never adds an article twice: the line already there takes the quantity typed, or keeps its own" do
    first = add("lait x2", by: other).value!

    expect(add("Lait").value!).to eq(first)
    expect(first.reload).to have_attributes(quantity: "2", added_by: other)
    expect(add("LAIT x6").value!.reload).to have_attributes(name: "LAIT", quantity: "6")
    expect(household.shopping_items.count).to eq(1)
  end

  it "unchecks an article in the basket" do
    item = create(:shopping_item, :checked, household:, name: "Pain", checked_by: other)

    add("pain")

    expect(item.reload).to have_attributes(checked_at: nil, checked_by: nil)
  end

  it "brings a cleared article back as new, without its old quantity" do
    item = create(:shopping_item, :cleared, household:, name: "Café", quantity: "3", added_by: other)

    expect(add("café").value!).to eq(item)
    expect(item.reload).to have_attributes(cleared_at: nil, checked_at: nil, quantity: nil, added_by: user)
  end

  it "refuses an empty name" do
    result = add("   ")

    expect(result.failure).to match([ :invalid, an_instance_of(ShoppingItem) ])
    expect(household.shopping_items).to be_empty
  end
end
