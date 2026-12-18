require "rails_helper"

# Critical journey: without a household, the app is unusable (see docs/tests.md).
RSpec.describe "Households", type: :system do
  it "creates a first household on first sign in, in the browser's time zone, then adds a second one and switches" do
    create(:user, email: "quentin@example.com", password: "passwordpassword")
    page.driver.browser.page.command("Emulation.setTimezoneOverride", timezoneId: "Europe/Paris")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"

    expect(page).to have_css("h1", text: "Créer un foyer")
    fill_in "Nom du foyer", with: "Maison"
    click_on "Créer le foyer"

    expect(page).to have_content("Foyer « Maison » créé.")
    expect(page).to have_css("#wall")

    visit settings_path # the toast is over its poster for a moment
    click_on "Adresse de la maison"
    expect(page).to have_select("Fuseau horaire", selected: "Europe/Paris")

    visit settings_path
    click_on "Mes foyers"
    click_on "+ Nouveau foyer"
    fill_in "Nom du foyer", with: "Case des Hauts"
    click_on "Créer le foyer"
    within("#wall section", text: "Réglages") { expect(page).to have_content("Case des Hauts") }

    visit households_path
    click_on "Choisir"

    within("#wall section", text: "Réglages") { expect(page).to have_content("Maison") }
    expect(page).to have_no_content("Case des Hauts")
  end
end
