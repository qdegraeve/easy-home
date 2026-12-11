require "rails_helper"

# Critical journey: on a computer, the shopping list shows a column per store, even one with nothing to buy; an
# article typed at the foot of a column goes to that store, and checked, it goes to the basket. A phone is unchanged.
RSpec.describe "Shopping list in columns on a computer", type: :system do
  after { page.current_window.resize_to(390, 844) }

  it "adds into the column of a store and checks into the basket" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    household = user.households.sole
    leclerc = create(:store, household:, name: "Leclerc")
    pharmacy = create(:store, household:, name: "Pharmacie")
    create(:shopping_item, household:, name: "Lait", store: leclerc)

    page.current_window.resize_to(1280, 900)
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Courses")
    expect(page).to have_no_css("nav[aria-label=Magasins]")

    within("section[aria-labelledby=store-#{pharmacy.id}]") do
      expect(page).to have_content("Rien à acheter ici.")
      find_field("Ajouter chez Pharmacie…").send_keys("doliprane", :enter)
      expect(page).to have_css("li", text: "Doliprane")
      expect(page).to have_no_content("Rien à acheter ici.")
    end

    within("section[aria-labelledby=store-#{leclerc.id}]") { click_on "Cocher « Lait »" }
    # In the page, beside the stores.
    within("#basket") { expect(page).to have_button("Remettre « Lait » dans la liste") }
    expect(page).to have_no_button("Panier : 1 article")
    expect(page).to have_no_css("section[aria-labelledby=store-#{leclerc.id}] li", text: "Lait")

    # The proposals open right under the field they complete.
    find_field("Ajouter un article…").send_keys("doli")
    proposals = find("[role=listbox]").rect
    field = find_field("Ajouter un article…").rect
    expect(proposals["y"]).to be_within(20).of(field["y"] + field["height"])
    expect(proposals["x"]).to eq(field["x"])
  end
end
