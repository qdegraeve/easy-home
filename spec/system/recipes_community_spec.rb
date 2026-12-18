require "rails_helper"

# Critical journey (ADR 0033): the recipes of the account's two households in one list, each with its household, the
# list filtered by household, and the sheet of a recipe of the other household, which does not change the active one.
# The kitchen opened to a guest comes later.
RSpec.describe "Recipes of the community", type: :system do
  let(:user) do
    create(:user, email: "camille@example.com", password: "passwordpassword", name: "Camille")
  end

  before do
    case_household = create(:household_member, user:, household: create(:household, name: "La Case")).household
    gite = create(:household_member, user:, household: create(:household, name: "Le Gîte")).household
    create(:recipe, household: case_household, name: "Rougail saucisses")
    create(:recipe, household: gite, name: "Salade de palmiste", ingredients: "2 palmistes")
    visit root_path
    fill_in "Ton adresse e-mail", with: "camille@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
  end

  it "shows the recipes of both households with their household, filters by household, opens the other one's sheet" do
    open_section("Cuisine")

    expect(page).to have_css("li", text: /Rougail saucisses\s+facile\s+La Case/)
    expect(page).to have_css("li", text: /Salade de palmiste\s+facile\s+Le Gîte/)
    expect(page).to have_css("h2", text: "Recettes 2")
    expect(page).to have_no_css("button[aria-label^='Changer de foyer']")

    select "Le Gîte", from: "Foyer"
    expect(page).to have_no_link("Rougail saucisses")
    expect(page).to have_link("Salade de palmiste")
    expect(page).to have_css("h2", text: "Recettes 1 sur 2")

    select "Tous les foyers", from: "Foyer"
    expect(page).to have_link("Rougail saucisses")

    click_on "Salade de palmiste"
    within("dialog#modal-dialog[open]") do
      expect(page).to have_css("h1", text: "Salade de palmiste")
      expect(page).to have_css("span", text: "Le Gîte")
      expect(page).to have_content("Dans la liste de La Case, où tu es.")
    end
    close_dialog

    open_section("Aujourd'hui")
    expect(page).to have_button("Changer de foyer, foyer actuel : La Case")
  end
end
