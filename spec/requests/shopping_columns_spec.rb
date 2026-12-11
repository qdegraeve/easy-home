require "rails_helper"

# The list by store (docs/maquettes/desktop/courses.html): a tint per store, given in turn, "N'importe où" neutral; on
# a computer every store is a column, even with nothing to buy, with its own field, and the chips are hidden.
RSpec.describe "Shopping list columns", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def section(id)
    response.parsed_body.at_css("section[aria-labelledby=#{id}]")
  end

  it "gives each store its tint, shows an empty store on a computer and a field to add into each store" do
    pharmacy = create(:store, household:, name: "Pharmacie")
    leclerc = create(:store, household:, name: "Leclerc")
    create(:shopping_item, household:, name: "Lait", store: leclerc)
    create(:shopping_item, household:, name: "Piles")
    sign_in

    get shopping_items_path(store: "all")
    expect(section("store-#{pharmacy.id}").at_css("h2")["class"]).to include("bg-store-1")
    expect(section("store-#{leclerc.id}").at_css("h2")["class"]).to include("bg-store-2")
    expect(section("store-anywhere").at_css("h2")["class"]).to include("bg-subtle")
    expect(section("store-#{pharmacy.id}").parent["class"]).to eq("hidden lg:block")
    expect(section("store-#{pharmacy.id}").text).to include("Rien à acheter ici.")
    expect(section("store-#{leclerc.id}").at_css("input[placeholder='Ajouter chez Leclerc…']")).to be_present
    expect(section("store-#{leclerc.id}").at_css("form")["hidden"]).to be_nil
    expect(section("store-anywhere").at_css("input[name='shopping_item[name]']")).to be_nil
    expect(response.parsed_body.at_css("nav[aria-label=Magasins]")["class"]).to include("lg:hidden")
  end

  it "keeps the chips and only the chosen store while one is chosen, the others rendered hidden for the page" do
    leclerc = create(:store, household:, name: "Leclerc")
    pharmacy = create(:store, household:, name: "Pharmacie")
    sign_in

    get shopping_items_path(store: leclerc.id)
    expect(section("store-#{pharmacy.id}").parent["hidden"]).to be_present
    expect(section("store-#{leclerc.id}").parent["hidden"]).to be_nil
    expect(section("store-#{leclerc.id}").at_css("form")["hidden"]).to be_present
    expect(response.parsed_body.at_css("nav[aria-label=Magasins]")["class"]).not_to include("lg:hidden")
  end

  it "shows the chip to create a store in words, also on a computer, while the household has none" do
    sign_in

    get shopping_items_path
    nav = response.parsed_body.at_css("nav[aria-label=Magasins]")
    expect(nav["class"]).not_to include("lg:hidden")
    expect(nav.css("a").map { |chip| chip.text.squish }).to eq([ "Nouveau magasin" ])
  end

  it "shows no chips to a guest while the household has no store, which they cannot create" do
    guest = create(:household_member, household:, role: :guest, guest_shopping_access: true).user
    sign_in(guest)

    get shopping_items_path
    expect(response.parsed_body.at_css("nav[aria-label=Magasins]")).to be_nil
  end

  it "lets a guest given the list add into the column of a store, which they cannot manage" do
    leclerc = create(:store, household:, name: "Leclerc")
    guest = create(:household_member, household:, role: :guest, guest_shopping_access: true).user
    sign_in(guest)

    get shopping_items_path(store: "all")
    expect(section("store-#{leclerc.id}").at_css("input[placeholder='Ajouter chez Leclerc…']")).to be_present
    post shopping_items_path, params: { shopping_item: { name: "Lait", store_id: leclerc.id } }
    expect(household.shopping_items.find_by(name: "Lait").store).to eq(leclerc)
  end
end
