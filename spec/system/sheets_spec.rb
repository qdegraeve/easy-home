require "rails_helper"

# Critical journey: on a computer, a sheet opens beside its list, with all its parts; Escape leads back to the list. A
# phone shows the sheet alone, one part at a time.
RSpec.describe "Sheets", type: :system do
  after { page.current_window.resize_to(390, 844) }

  it "opens a plant beside the others and comes back with Escape, and alone on a phone" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    [ "Monstera", "Basilic" ].each { |name| create(:plant, :watered, household: user.households.sole, name:) }

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
    page.current_window.resize_to(1280, 900)
    open_section("Plantes")
    click_on "Monstera"
    expect(page).to have_css("h1", text: "Monstera")
    expect(page).to have_css("aside a[aria-current=page]", text: "Monstera")
    expect(page).to have_css("h2", text: "Journal")
    expect(page).to have_css("h2", text: "Suivi photo")
    expect(page).to have_no_css("nav[aria-label='Parties de la fiche']")

    within("aside") { click_on "Basilic" }
    expect(page).to have_css("h1", text: "Basilic")
    find("body").send_keys(:escape)
    expect(page).to have_css("h1", text: "Plantes")

    page.current_window.resize_to(390, 844)
    click_on "Monstera"
    expect(page).to have_css("nav[aria-label='Parties de la fiche']")
    expect(page).to have_no_css("aside")
    expect(page).to have_no_css("h2", text: "Journal")
    click_on "Historique"
    expect(page).to have_css("h2", text: "Journal")
    click_on "← Plantes"
    expect(page).to have_css("h1", text: "Plantes")
  end
end
