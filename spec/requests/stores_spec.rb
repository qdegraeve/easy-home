require "rails_helper"

# Where to buy (docs/conception/liste-de-courses.md, § 2): the stores of the household, a chip each on the list.
RSpec.describe "Stores and the shopping list", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }
  let(:leclerc) { create(:store, household:, name: "Leclerc") }
  let(:pharmacy) { create(:store, household:, name: "Pharmacie") }

  before { post session_path, params: { email: user.email, password: "passwordpassword" } }

  def item(name, **attributes)
    create(:shopping_item, household:, name:, **attributes)
  end

  def page
    response.parsed_body
  end

  # The stores shown: every one is rendered, the chip chosen hides the others (store_filter_controller.js).
  def groups
    page.css("main section[aria-labelledby^=store]").reject { |section| section.parent["hidden"] }.map do |section|
      [ section.at_css("h2").text.squish, section.css("ul > li a[href$='/edit']").map { |row| row.text.squish } ]
    end
  end

  it "groups by store then aisle, N'importe où last, and keeps the chip chosen on this phone" do
    item("Piles AA")
    item("Lait", store: leclerc, aisle: "Frais")
    item("Pain", store: leclerc, aisle: "Boulangerie")
    item("Dentifrice", store: pharmacy)

    get shopping_items_path
    expect(page.css("nav[aria-label=Magasins] a").map { |chip| chip.text.squish.presence || chip["aria-label"] })
      .to eq([ "Tout", "Leclerc", "Pharmacie", "Nouveau magasin" ])
    expect(groups).to eq([
      [ "Leclerc 2", %w[Pain Lait] ], [ "Pharmacie 1", %w[Dentifrice] ], [ "N'importe où 1", [ "Piles AA" ] ]
    ])
    aisles = page.css("section[aria-labelledby=store-#{leclerc.id}] h3").map { |aisle| aisle.text.squish }
    expect(aisles).to eq(%w[Boulangerie Frais])

    get shopping_items_path(store: pharmacy.id)
    expect(groups).to eq([ [ "Pharmacie 1", %w[Dentifrice] ], [ "N'importe où 1", [ "Piles AA" ] ] ])
    expect(page.at_css("input[name='shopping_item[name]']")["placeholder"]).to eq("Ajouter chez Pharmacie…")
    expect(page.at_css("input[name='shopping_item[store_id]']")["value"]).to eq(pharmacy.id.to_s)

    get shopping_items_path
    expect(page.at_css("nav[aria-label=Magasins] a[aria-current]").text).to eq("Pharmacie")
    get shopping_items_path(store: "all")
    expect(groups.size).to eq(3)
    get shopping_items_path
    expect(page.at_css("nav[aria-label=Magasins] a[aria-current]").text).to eq("Tout")
  end

  it "puts what is typed in the store chosen, and offers the stores for an article added without one" do
    pharmacy
    post shopping_items_path, params: { shopping_item: { name: "Lait", store_id: leclerc.id } }
    expect(household.shopping_items.find_by(name: "Lait").store).to eq(leclerc)

    post shopping_items_path, params: { shopping_item: { name: "Ampoule", store_id: "" } },
                              headers: { "X-Background-Submit" => "1" }
    ampoule = household.shopping_items.find_by(name: "Ampoule")
    expect(response.headers["X-Background-Place"]).to eq(ampoule.id.to_s)
    get shopping_items_path
    # One template for the whole list, copied into the row by the page.
    place = page.at_css("template[data-background-submit-target=placeTemplate]")
    expect(place["data-url"]).to eq("/courses/ITEM_ID/placement")
    expect(place.children.to_html).to include("Leclerc", "Pharmacie")
    expect(page.css("main li [role=group]")).to be_empty # none rendered in the rows

    patch shopping_item_placement_path(ampoule), params: { store_id: pharmacy.id }
    expect(ampoule.reload.store).to eq(pharmacy)
    patch shopping_item_placement_path(ampoule), params: { store_id: pharmacy.id + 1000 }
    expect(response).to have_http_status(:not_found)
    patch shopping_item_placement_path(ampoule), params: { store_id: "" }
    expect(ampoule.reload.store).to be_nil
  end

  it "changes the store and the aisle from the sheet of an article, another aisle typed included" do
    milk = item("Lait")

    get edit_shopping_item_path(milk)
    expect(page.css("fieldset").first.css("label").map { |chip| chip.text.squish }).to eq([ "N'importe où" ])
    leclerc
    get edit_shopping_item_path(milk)
    expect(page.css("fieldset").first.css("label").map { |chip| chip.text.squish })
      .to eq([ "N'importe où", "Leclerc" ])
    expect(page.css("fieldset").last.css("label").map { |chip| chip.text.squish }.first(3))
      .to eq([ "Sans rayon", "Fruits et légumes", "Boulangerie" ])

    patch shopping_item_path(milk),
          params: { shopping_item: { store_id: leclerc.id, aisle: "Frais", other_aisle: "" } }
    expect(milk.reload).to have_attributes(store: leclerc, aisle: "Frais")
    patch shopping_item_path(milk), params: { shopping_item: { aisle: "Frais", other_aisle: "Vrac" } }
    expect(milk.reload.aisle).to eq("Vrac")
    patch shopping_item_path(milk), params: { shopping_item: { aisle: "", other_aisle: " frais " } }
    expect(milk.reload.aisle).to eq("Frais")
    patch shopping_item_path(milk), params: { shopping_item: { store_id: "", aisle: "" } }
    expect(milk.reload).to have_attributes(store: nil, aisle: nil)
  end

  it "adds a store from the + chip and shows the list with it chosen, renames it, deletes it" do
    get new_store_path
    expect(response).to have_http_status(:ok)
    post stores_path, params: { store: { name: "Jardinerie" } }
    store = household.stores.sole
    expect(response).to redirect_to(shopping_items_path(store: store.id))

    post stores_path, params: { store: { name: "jardinerie" } }
    expect(response).to have_http_status(:unprocessable_content)

    patch store_path(store), params: { store: { name: "Gamm Vert" } }
    expect(store.reload.name).to eq("Gamm Vert")
    item("Terreau", store:)
    get stores_path
    expect(page.at_css("main li").text.squish).to eq("Gamm Vert 1 article à acheter")
    expect(page.at_css("main li a")["href"]).to eq(edit_store_path(store))

    delete store_path(store)
    expect(flash[:notice]).to eq("Magasin « Gamm Vert » supprimé.")
    expect(household.shopping_items.sole.store).to be_nil
  end

  it "never uses the stores of another household" do
    leclerc
    elsewhere = create(:store, name: "Ailleurs")
    milk = item("Lait")

    post shopping_items_path, params: { shopping_item: { name: "Pain", store_id: elsewhere.id } }
    expect(household.shopping_items.find_by(name: "Pain").store).to be_nil
    patch shopping_item_placement_path(milk), params: { store_id: elsewhere.id }
    expect(response).to have_http_status(:not_found)
    patch shopping_item_path(milk), params: { shopping_item: { store_id: elsewhere.id } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(milk.reload.store).to be_nil
    get shopping_items_path(store: elsewhere.id)
    expect(page.at_css("nav[aria-label=Magasins] a[aria-current]").text).to eq("Tout")
    cookies[:shopping_store] = elsewhere.id.to_s
    get shopping_items_path
    expect(page.at_css("nav[aria-label=Magasins] a[aria-current]").text).to eq("Tout")

    get edit_store_path(elsewhere)
    expect(response).to have_http_status(:not_found)
    delete store_path(elsewhere)
    expect(response).to have_http_status(:not_found)
    expect(elsewhere.reload).to be_present
  end

  it "is closed to a guest" do
    guest = create(:household_member, household:, role: :guest, guest_full_access: true).user
    post session_path, params: { email: guest.email, password: "passwordpassword" }

    get stores_path
    expect(response).to have_http_status(:forbidden)
    post stores_path, params: { store: { name: "Leclerc" } }
    expect(response).to have_http_status(:forbidden)
    expect(household.stores).to be_empty
  end
end
