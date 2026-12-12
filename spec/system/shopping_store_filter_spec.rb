require "rails_helper"

# Critical journey: a store chip is chosen in the page itself, without loading it again (store_filter_controller.js):
# only that store and "N'importe où" are shown, the articles typed go there, a refresh by morphing (an article added)
# keeps the choice, and so does a later visit (a cookie). "Tout" brings every store back.
RSpec.describe "Choosing a store of the shopping list", type: :system do
  it "chooses a store without loading the page, adds into it, keeps it on a reload, and goes back to Tout" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    household = user.households.sole
    supermarket = create(:store, household:, name: "Supermarché")
    pharmacy = create(:store, household:, name: "Pharmacie")
    create(:shopping_item, household:, name: "Lait", store: supermarket)
    create(:shopping_item, household:, name: "Dentifrice", store: pharmacy)
    create(:shopping_item, household:, name: "Piles")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Courses")
    expect(page).to have_css("section[aria-labelledby=store-#{supermarket.id}]")
    page.execute_script("window.sameShoppingPage = true")

    click_on "Pharmacie"
    expect(page).to have_css("nav[aria-label=Magasins] a[aria-current=true]", text: "Pharmacie")
    expect(page).to have_no_css("section[aria-labelledby=store-#{supermarket.id}]")
    expect(page).to have_css("section[aria-labelledby=store-#{pharmacy.id}]", text: "Dentifrice")
    expect(page).to have_css("section[aria-labelledby=store-anywhere]", text: "Piles")

    find_field("Ajouter chez Pharmacie…").send_keys("pansements", :enter)
    expect(page).to have_css("section[aria-labelledby=store-#{pharmacy.id}] li", text: "Pansements")
    # Refreshed by morphing: the other store stays hidden, and the page was never loaded again.
    expect(page).to have_no_css("section[aria-labelledby=store-#{supermarket.id}]")
    expect(page.evaluate_script("window.sameShoppingPage")).to be(true)
    expect(household.shopping_items.find_by(name: "Pansements").store).to eq(pharmacy)

    visit shopping_items_path
    expect(page).to have_css("nav[aria-label=Magasins] a[aria-current=true]", text: "Pharmacie")
    expect(page).to have_field("Ajouter chez Pharmacie…")
    expect(page).to have_no_css("section[aria-labelledby=store-#{supermarket.id}]")

    click_on "Tout"
    expect(page).to have_css("nav[aria-label=Magasins] a[aria-current=true]", text: "Tout")
    expect(page).to have_css("section[aria-labelledby=store-#{supermarket.id}]", text: "Lait")
    expect(page).to have_field("Ajouter un article…")
    page.refresh
    expect(page).to have_css("section[aria-labelledby=store-#{supermarket.id}]", text: "Lait")
    expect(page).to have_css("nav[aria-label=Magasins] a[aria-current=true]", text: "Tout")
  end
end
