require "rails_helper"

# Critical journey: moving between the sections of the app through the wall, and cancelling a completion from the
# day it was done on (see docs/tests.md).
RSpec.describe "Sections", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 18:30")) { example.run } }

  it "goes from Aujourd'hui to a plant and the history, cancels a watering, then does it from the wall" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    create(
      :plant,
      :watered,
      household: user.households.sole,
      name: "Basilic",
      interval_days: 3,
      last_watered_at: Time.zone.parse("2026-11-12 08:00")
    )

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Aujourd'hui")
    click_on "J'ai arrosé : Basilic"
    expect(page).to have_no_css("section[aria-labelledby=late]")

    open_plant("Basilic")
    expect(page).to have_css("h1", text: "Basilic")

    open_history
    # In a browser the page shows its title (the Android app shows it in its top bar instead).
    expect(page.evaluate_script("document.querySelector('h1').getBoundingClientRect().width")).to be > 1
    expect(page).to have_content("Arrosage · 1 plante")
    expect(page).to have_content("Fait aujourd'hui par toi")

    open_section("Aujourd'hui")
    within("section[aria-labelledby=done-today]") { click_on "Annuler « Arrosage · Basilic » du lun 16 nov." }
    within("dialog", text: "de l'historique ? La prochaine échéance sera recalculée.") do
      expect(page).to have_button("Garder")
      click_on "Retirer"
    end
    expect(page).to have_content("Arrosage annulé, prochaine échéance recalculée.")
    expect(page).to have_no_css("section[aria-labelledby=done-today]")

    open_section("Aujourd'hui")
    within("section[aria-labelledby=late]") { expect(page).to have_button("J'ai arrosé : Basilic") }

    # The same from the wall: the first thing to do, done in one tap.
    open_wall
    within("#wall") do
      expect(page).to have_content("Arroser Basilic")
      click_on "C'est fait : Arroser Basilic"
      expect(page).to have_content("Plus rien à faire")
      expect(page).to have_content("Tout le monde a bu")
    end
  end

  it "goes back, in a browser, to the page the sheet was opened from, through its tabs, else to its list" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    create(:plant, :watered, household: user.households.sole, name: "Basilic", interval_days: 3,
                             last_watered_at: Time.zone.parse("2026-11-12 08:00"))

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Aujourd'hui")
    click_on "Détails : Arroser Basilic"
    expect(page).to have_css("h1", text: "Basilic")
    click_on "Historique"
    expect(page).to have_current_path(/tab=history/)

    click_on "← Plantes"
    expect(page).to have_current_path(today_path)

    # Reloaded, the page behind is unknown: the link leads to the list.
    go_forward
    expect(page).to have_current_path(/tab=history/)
    refresh
    click_on "← Plantes"
    expect(page).to have_current_path(plants_path)

    # Never back to a form already sent: after a change, the link leads to the list.
    click_on "Basilic", match: :first
    click_on "Modifier"
    click_on "Enregistrer"
    expect(page).to have_css("h1", text: "Basilic")
    click_on "← Plantes"
    expect(page).to have_current_path(plants_path)
  end

  it "deletes a plant in place of its page: going back never shows it again" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    create(:plant, :watered, household: user.households.sole, name: "Basilic")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_plant("Basilic")
    click_on "Supprimer"
    within("dialog") { click_on "Supprimer" }
    expect(page).to have_css("h1", text: "Plantes")
    expect(page).to have_no_link("Basilic")
    expect(page).to have_current_path(plants_path)

    page.go_back
    expect(page).to have_current_path(plants_path)
    expect(page).to have_css("h1", text: "Plantes")
  end
end
