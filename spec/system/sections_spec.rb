require "rails_helper"

# Critical journey: moving between the sections of the app with the tab bar, and cancelling a completion from the
# day it was done on (see docs/tests.md).
RSpec.describe "Sections", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 18:30")) { example.run } }

  it "goes from Aujourd'hui to Maison, Plantes, a plant and the history, then cancels a watering from its day" do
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
    expect(page).to have_css("nav[aria-label=Sections] a[aria-current=page]", text: "Aujourd'hui")
    click_on "1 en retard"
    click_on "J'ai arrosé : Basilic"
    expect(page).to have_content("Plus rien en retard.")

    open_plant("Basilic")
    expect(page).to have_css("h1", text: "Basilic")
    expect(page).to have_css("nav[aria-label=Sections] a[aria-current=true]", text: "Maison")

    go_to_tab("Historique")
    expect(page).to have_css("h1", text: "Historique")
    # In a browser the page shows its title (the Android app shows it in its top bar instead).
    expect(page.evaluate_script("document.querySelector('h1').getBoundingClientRect().width")).to be > 1
    expect(page).to have_css("nav[aria-label=Sections] a[aria-current=page]", text: "Historique")
    expect(page).to have_content("Arrosage · 1 plante")
    expect(page).to have_content("Fait aujourd'hui par toi")

    go_to_tab("Aujourd'hui")
    within("section[aria-labelledby=done-today]") { click_on "Annuler « Arrosage · Basilic » du lun 16 nov." }
    within("dialog", text: "de l'historique ? La prochaine échéance sera recalculée.") do
      expect(page).to have_button("Garder")
      click_on "Retirer"
    end
    expect(page).to have_content("Arrosage annulé, prochaine échéance recalculée.")
    expect(page).to have_no_css("section[aria-labelledby=done-today]")

    go_to_tab("Aujourd'hui")
    click_on "1 en retard"
    expect(page).to have_button("J'ai arrosé : Basilic")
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
