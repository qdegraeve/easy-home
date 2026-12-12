require "rails_helper"

# Critical journey: changing a location signals the analyses of its plants to review, and the analysis is restarted
# plant by plant (see docs/tests.md and docs/ux/revue-ux.md, "Changement d'emplacement et analyses").
RSpec.describe "Change of a location", type: :system do
  include ActiveJob::TestHelper

  it "changes the exposure of a location, sees the analysis to review, restarts it, and the signal goes" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    household = user.households.sole
    terrace = create(:location, household:, name: "Terrasse", exposure: :partial_shade, sheltered: true)
    lemon = create(:plant, :watered, household:, name: "Citronnier", location: terrace)
    create(:plant_analysis, :done, plant: lemon, place: lemon.place)

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"

    open_section("Plantes")
    expect(page).to have_no_content("nalyse à revoir")
    click_on "Gérer les emplacements"
    click_link "Terrasse"
    expect(page).to have_content("signalera l'analyse de sa plante à revoir")
    find("label", text: "Plein soleil").click
    uncheck "Abrité du vent"
    click_on "Enregistrer"
    expect(page).to have_content("Emplacement « Terrasse » modifié.")

    open_section("Plantes")
    expect(page).to have_content("Analyse à revoir : le lieu a changé")
    click_on "Citronnier"
    expect(page).to have_content(
      "Lors de la dernière analyse : mi-ombre, abrité du vent. Maintenant : plein soleil, exposé au vent."
    )

    # In the panel over the plant page, the note prefilled.
    click_on "Relancer l'analyse"
    within("dialog#modal-dialog[open]") do
      expect(page).to have_field(
        "Une question, une remarque ? (facultatif)",
        with: "Lieu changé depuis la dernière analyse : avant mi-ombre, abrité du vent, maintenant plein soleil, " \
              "exposé au vent."
      )
      click_on "Lancer l'analyse"
      expect(page).to have_content("Analyse en cours")
    end

    # While the new analysis runs, the restart is not offered again; once done in the new place, the signal goes.
    close_dialog
    expect(page).to have_content("Analyse en cours")
    expect(page).to have_no_content("Analyse à revoir")
    perform_enqueued_jobs
    expect(page).to have_content("À surveiller")
    expect(page).to have_no_content("Analyse à revoir")
  end
end
