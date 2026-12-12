require "rails_helper"

# Critical journeys: adding a plant, watering, correction, archiving (see docs/tests.md).
RSpec.describe "Plants", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  it "adds a plant, waters it, fixes the log, changes the interval, archives then restores it" do
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    click_on "Ajouter"
    click_on "Une plante"

    # Invalid input (the browser blocks the others): the server error shows and values are kept. The household has no
    # place yet: the one of this first plant is typed here.
    fill_in "Nom", with: "   "
    fill_in "Où est-elle ?", with: "Terrasse"
    find("label", text: "Mi-ombre").click
    fill_in "Arrosage", with: "2"
    find("summary", text: "Plus de détails").click
    fill_in "Dernier arrosage", with: Date.new(2026, 11, 14)
    click_on "Ajouter la plante"
    expect(page).to have_content("Nom doit être rempli(e)")
    expect(page).to have_field("Arrosage", with: "2")
    expect(page).to have_field("Où est-elle ?", with: "Terrasse")

    fill_in "Nom", with: "Basilic"
    click_on "Ajouter la plante"
    expect(page).to have_content("Plante « Basilic » ajoutée.")
    expect(page).to have_content("Tous les 2 jours")
    expect(page).to have_content("Prochain arrosage :\naujourd'hui")
    expect(page).to have_content("Dernier arrosage : sam 14 nov.")
    expect(page).to have_content(/Terrasse ·\s+Mi-ombre/)

    # Watering from the home page, once a day.
    open_section("Aujourd'hui")
    expect(page).to have_content("Aujourd'hui · 1")
    click_on "J'ai arrosé : Basilic"
    expect(page).to have_content("Arrosage noté pour « Basilic ».")
    expect(page).to have_content("Rien à faire aujourd'hui.")

    # Back to the home page: the message of the watering is not shown again from Turbo's cache.
    click_link "Le mur"
    expect(page).to have_css("#wall")
    page.go_back
    expect(page).to have_content("Rien à faire aujourd'hui.")
    expect(page).to have_no_content("Arrosage noté pour « Basilic ».")
    # The cached page is a preview until Turbo has rendered the fresh one: clicking before would hit a removed node.
    expect(page).to have_no_css("html[data-turbo-preview]")
    expect(page).to have_no_css("html[aria-busy]")

    open_plant("Basilic")
    expect(page).to have_content("Prochain arrosage :\ndans 2 j")
    expect(page).to have_content("Arrosée aujourd'hui")
    expect(page).to have_no_button("J'ai arrosé : Basilic")

    # Correction: today's watering was a mistake.
    open_plant_tab("Historique")
    click_on "Annuler l'arrosage du lun 16 nov."
    within("dialog", text: "Le prochain arrosage sera recalculé.") { click_on "Retirer" }
    expect(page).to have_content("Arrosage annulé, prochaine échéance recalculée.")
    expect(page).to have_content("Prochain arrosage :\naujourd'hui")
    expect(page).to have_content("Dernier arrosage : sam 14 nov.")
    expect(page).to have_button("J'ai arrosé : Basilic")

    # Watered from the list of the plants too, and undone from the toast.
    open_section("Plantes")
    click_on "J'ai arrosé : Basilic"
    expect(page).to have_content("Tous les 2 jours · dans 2 j")
    expect(page).to have_no_button("J'ai arrosé : Basilic")
    within("[data-controller=toast]") { click_on "Annuler" }
    expect(page).to have_button("J'ai arrosé : Basilic")
    open_plant("Basilic")

    # New interval: the occurrence is rescheduled from the last watering (Nov 14 + 5 days).
    click_on "Modifier"
    fill_in "Arrosage", with: "5"
    click_on "Enregistrer"
    expect(page).to have_content("Plante enregistrée.")
    expect(page).to have_content("Tous les 5 jours")
    expect(page).to have_content("Prochain arrosage :\ndans 3 j")

    # Archiving: no more reminders, the log remains.
    click_on "Modifier"
    click_on "Archiver"
    within("dialog") { click_on "Revenir" }
    expect(page).to have_no_css("dialog[open]")
    expect(page).to have_no_content("Plante « Basilic » archivée.")
    click_on "Archiver"
    expect(page).to have_css("dialog[open] button[data-tone='']", text: "Archiver")
    within("dialog", text: "Les rappels s'arrêtent") { click_on "Archiver" }
    expect(page).to have_content("Plante « Basilic » archivée.")
    expect(page).to have_content("plus de rappel")
    expect(page).to have_no_button("J'ai arrosé : Basilic")
    click_on "← Plantes"
    expect(page).to have_content("Plantes archivées · 1")

    # Restore a few days later: watering resumes, late but within its tolerance (every 5 days: 1 day), so that it is
    # not missed at once.
    travel 7.days
    find("summary", text: "Plantes archivées · 1").click
    click_on "Basilic"
    # Turbo first shows the cached copy of this page (a preview), then replaces it: wait for the real page, or the
    # click could hit a button of the preview just removed.
    expect(page).to have_current_path(%r{/plants/\d+\z})
    expect(page).to have_no_css("html[data-turbo-preview]")
    click_on "Restaurer"
    expect(page).to have_content("Plante « Basilic » restaurée.")
    expect(page).to have_content("Prochain arrosage :\nprévu hier")
    expect(page).to have_button("J'ai arrosé : Basilic")
  end
end
