require "rails_helper"

# Critical journey (ADR 0033): the addresses of the account's two households in one list, each with its household, the
# list filtered by household, and the sheet of an address of the other household, which does not change the active one.
RSpec.describe "Addresses of the community", type: :system do
  let(:user) do
    create(:user, email: "camille@example.com", password: "passwordpassword", name: "Camille")
  end

  before do
    case_household = create(:household_member, user:, household: create(:household, name: "La Case")).household
    gite = create(:household_member, user:, household: create(:household, name: "Le Gîte")).household
    create(:contact, household: case_household, name: "Dr Payet", category: "health")
    create(:contact, household: gite, name: "Alain Plombier", category: "repairs", phone: "0262 12 34 56")
    visit root_path
    fill_in "Ton adresse e-mail", with: "camille@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
  end

  it "finds an address of the other household, filters by household, opens its sheet without changing household" do
    open_section("Adresses")

    expect(page).to have_css("li", text: /Dr Payet\s+La Case/)
    expect(page).to have_css("li", text: /Alain Plombier\s+Le Gîte/)

    fill_in "Chercher une adresse", with: "plombier"
    expect(page).to have_no_link("Dr Payet")
    expect(page).to have_link("Alain Plombier")
    fill_in "Chercher une adresse", with: ""

    select "La Case", from: "Foyer"
    expect(page).to have_no_link("Alain Plombier")
    expect(page).to have_link("Dr Payet")

    select "Tous les foyers", from: "Foyer"
    click_link("Alain Plombier", match: :first)
    within("dialog#modal-dialog[open]") do
      expect(page).to have_css("h1", text: "Alain Plombier")
      expect(page).to have_css("span", text: "Le Gîte")
      expect(page).to have_content("0262 12 34 56")
    end
    close_dialog

    open_section("Aujourd'hui")
    expect(page).to have_button("Changer de foyer, foyer actuel : La Case")
  end
end
