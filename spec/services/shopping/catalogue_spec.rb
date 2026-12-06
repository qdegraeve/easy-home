require "rails_helper"

# The catalogue of the household (docs/conception/liste-de-courses.md, § 5): what an article became is kept for the
# next time it is typed, and its purchases are counted.
RSpec.describe "Shopping catalogue" do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }
  let(:user) { create(:user) }
  let(:leclerc) { create(:store, household:, name: "Leclerc") }
  let(:pharmacy) { create(:store, household:, name: "Pharmacie") }

  def add(text, store: nil)
    Shopping::AddItem.new.call(household:, user:, text:, store:).value!
  end

  def product(name)
    household.shopping_products.find_by(key: Shopping::NameKey.call(name))
  end

  def clear(item)
    Shopping::CheckItem.new.call(item:, user:)
    Shopping::ClearChecked.new.call(household:)
  end

  it "ranges an article typed again where it was put the last time, with its aisle" do
    toothpaste = add("Dentifrice")
    Shopping::UpdateItem.new.call(item: toothpaste, params: { store_id: pharmacy.id.to_s, aisle: "Hygiène" })
    clear(toothpaste)

    expect(add("dentifrice")).to have_attributes(store: pharmacy, aisle: "Hygiène")
    expect(product("Dentifrice")).to have_attributes(store: pharmacy, aisle: "Hygiène", name: "Dentifrice")
  end

  it "keeps the last choice: the store chosen with a chip, or a store given in one tap" do
    toothpaste = add("Dentifrice", store: pharmacy)
    expect(product("Dentifrice").store).to eq(pharmacy)
    clear(toothpaste)

    expect(add("Dentifrice", store: leclerc).store).to eq(leclerc)
    expect(product("Dentifrice").store).to eq(leclerc)

    bulbs = add("Ampoule")
    Shopping::PlaceItem.new.call(item: bulbs, store: leclerc)
    expect(product("Ampoule").store).to eq(leclerc)
  end

  it "dates each addition and counts each purchase, one less when the clearing is undone" do
    travel_to(Time.zone.parse("2026-12-06 10:00")) { clear(add("Lait")) }
    travel_to(Time.zone.parse("2026-12-06 11:00")) { add("lait") }
    expect(product("Lait")).to have_attributes(purchases_count: 1, last_added_at: Time.zone.parse("2026-12-06 11:00"))

    milk = household.shopping_items.find_by(key: "lait")
    Shopping::CheckItem.new.call(item: milk, user:)
    ids = Shopping::ClearChecked.new.call(household:).value!
    expect(product("Lait").purchases_count).to eq(2)
    Shopping::RestoreCleared.new.call(household:, ids:)
    expect(product("Lait").purchases_count).to eq(1)
  end

  it "counts back once for two Annuler of the same clearing (a double tap, two phones)" do
    milk = add("Lait")
    Shopping::CheckItem.new.call(item: milk, user:)
    ids = Shopping::ClearChecked.new.call(household:).value!

    Shopping::RestoreCleared.new.call(household:, ids:)
    expect(Shopping::RestoreCleared.new.call(household:, ids:)).to be_failure
    expect(product("Lait").purchases_count).to eq(0)
  end

  it "forgets a store deleted, the article staying in the catalogue" do
    add("Lait", store: leclerc)

    Shopping::RemoveStore.new.call(store: leclerc)

    expect(product("Lait").store).to be_nil
  end
end
