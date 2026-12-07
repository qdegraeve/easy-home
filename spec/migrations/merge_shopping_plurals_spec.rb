require "rails_helper"
require Rails.root.join("db/migrate/20261206200000_merge_shopping_plurals")

# Data transformation (docs/tests.md): singular and plural become the same article, in the lists and the catalogues.
RSpec.describe MergeShoppingPlurals do
  let(:migration) { described_class.new.tap { _1.verbose = false } }
  let(:household) { create(:household) }

  # A row as it was before: its key without the plural rule.
  def old_row(model, name, **attributes)
    model.insert_all!([ { household_id: household.id, name:, key: name.downcase, created_at: Time.current,
                          updated_at: Time.current, **attributes } ])
    model.find_by!(household_id: household.id, key: name.downcase)
  end

  it "merges the lines of a list that become the same article, keeping the one still to buy" do
    to_buy = old_row(ShoppingItem, "Avocats", quantity: "3")
    in_basket = old_row(ShoppingItem, "Avocat", checked_at: 1.hour.ago)
    alone = old_row(ShoppingItem, "Lait")
    elsewhere = create(:shopping_item, name: "Avocat")

    migration.up

    expect(household.shopping_items.pluck(:id, :key)).to contain_exactly([ to_buy.id, "avocat" ], [ alone.id, "lait" ])
    expect(ShoppingItem.exists?(in_basket.id)).to be(false)
    expect(to_buy.reload.quantity).to eq("3")
    expect(elsewhere.reload.key).to eq("avocat")
  end

  it "merges the articles of a catalogue, keeping the most recently added with the purchases of both" do
    old_row(ShoppingProduct, "Yaourts", purchases_count: 4, last_added_at: 2.days.ago)
    recent = old_row(ShoppingProduct, "Yaourt", purchases_count: 1, last_added_at: 1.hour.ago, aisle: "Frais")

    migration.up

    expect(household.shopping_products.sole).to have_attributes(id: recent.id, key: "yaourt", purchases_count: 5,
                                                                aisle: "Frais")
  end

  it "keeps the store and the aisle learned by the older article when the most recent has none" do
    leclerc = create(:store, household:, name: "Leclerc")
    old_row(
      ShoppingProduct, "Choux-fleurs", store_id: leclerc.id, aisle: "Fruits et légumes", last_added_at: 2.days.ago
    )
    old_row(ShoppingProduct, "Chou-fleur", last_added_at: 1.hour.ago)

    migration.up

    expect(household.shopping_products.sole)
      .to have_attributes(key: "chou-fleur", store_id: leclerc.id, aisle: "Fruits et légumes")
  end
end
