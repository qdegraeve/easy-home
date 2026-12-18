require "rails_helper"

# Critical journey (ADR 0033): the recipes of the account's two households in one list, each with its household, the
# list filtered by household, and the sheet of a recipe of the other household, which does not change the active one.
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

# Critical journey (docs/conception/plusieurs-foyers.md, § 6): the owner of a household opens its kitchen to a guest,
# who sees their own recipes and the other household's, filters by household and gives their opinion on one.
RSpec.describe "Recipes of a household opened to a guest", type: :system do
  def sign_in(email)
    visit new_session_path
    fill_in "Ton adresse e-mail", with: email
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
  end

  it "lets the owner open the kitchen, then the guest see both kitchens, filter by household and rate a recipe" do
    paul_household = create(:household, name: "Chez Paul")
    paul = create(:household_member, household: paul_household, role: :manager, user: create(:user, name: "Paul")).user
    camille = create(:user, name: "Camille")
    create(:household_member, user: camille, household: create(:household, name: "La Case"))
    guest = create(:household_member, user: camille, household: paul_household, role: :guest)
    create(:recipe, household: camille.households.find_by(name: "La Case"), name: "Rougail saucisses")
    create(:recipe, household: paul_household, name: "Cari de Paul")

    sign_in(paul.email)
    visit edit_member_path(guest)
    check "La cuisine"
    click_on "Enregistrer les accès"
    expect(page).to have_content("Accès de Camille enregistrés.")

    using_session(:guest) do
      TimeBudget.time_browser_boot { page.driver.browser } # a second Chrome, out of the budget
      sign_in(camille.email)
      open_section("Cuisine")
      expect(page).to have_link("Rougail saucisses")
      expect(page).to have_link("Cari de Paul")

      select "Chez Paul", from: "Foyer"
      expect(page).to have_no_link("Rougail saucisses")

      click_on "Cari de Paul"
      within("dialog#modal-dialog[open]") do
        expect(page).to have_css("h1", text: "Cari de Paul")
        expect(page).to have_no_link("Modifier")
        click_on "Notes"
        click_on "On adore"
        expect(page).to have_css("button[aria-pressed=true]", text: "On adore")
      end
    end
    expect(RecipeRating.sole).to have_attributes(user: camille, value: 2)
  end
end
