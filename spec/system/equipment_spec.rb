require "rails_helper"

# Critical journey: an equipment and its upkeep (see docs/tests.md and docs/conception/equipements-et-taches.md).
# Added from the "+" of Maison with what is good to know, a task added from its page with how to do it and a photo,
# done from "Aujourd'hui" where it shows the equipment's name, a photo of the equipment, then the equipment deleted
# with its tasks.
RSpec.describe "Equipment", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  it "adds an equipment, a task of its upkeep, does it from Aujourd'hui, then deletes the equipment" do
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"

    open_add_menu
    click_on "Un équipement"
    find("label", text: "Climatisation").click
    fill_in "Nom", with: "Clim de la chambre"
    find("summary", text: "Ajouter ce qui est bon à savoir").click
    fill_in "À savoir", with: "Filtre réf. F-42."
    click_on "Ajouter l'équipement"
    expect(page).to have_content("Équipement « Clim de la chambre » ajouté.")
    expect(page).to have_content("Filtre réf. F-42.")

    click_on "Ajouter une tâche"
    fill_in "Tâche", with: "Nettoyer le filtre"
    fill_in "Date", with: Date.new(2026, 11, 16)
    fill_in "Comment faire", with: "Ouvrir le capot, rincer le filtre."
    click_on "Ajouter la tâche"
    expect(page).to have_content("Tâche « Nettoyer le filtre » ajoutée.")

    open_section("Aujourd'hui")
    expect(page).to have_content(/Nettoyer le filtre\s+Clim de la chambre · aujourd'hui/)
    within("section[aria-labelledby=due-today]") { click_link "Nettoyer le filtre" }
    expect(page).to have_content("Ouvrir le capot, rincer le filtre.")
    attach_file "Nouvelle photo", file_fixture("plant.png").expand_path.to_s # sent once chosen
    expect(page).to have_content("Photo ajoutée.")
    expect(page).to have_css("section[aria-labelledby=task-photos] img")
    find("section[aria-labelledby=task-photos] a").click
    click_on "Supprimer la photo"
    within("dialog", text: "Supprimer cette photo ?") { click_on "Supprimer la photo" }
    expect(page).to have_content("Photo supprimée.")
    expect(page).to have_css("h1", text: "Nettoyer le filtre") # back on the sheet
    expect(page).to have_no_css("section[aria-labelledby=task-photos] img")
    attach_file "Nouvelle photo", file_fixture("plant.png").expand_path.to_s
    expect(page).to have_content("Photo ajoutée.")
    click_on "Marquer comme fait : Nettoyer le filtre"
    expect(page).to have_content("Nettoyer le filtre noté pour « Clim de la chambre ».")

    open_section("Équipements")
    click_on "Clim de la chambre"
    click_on "Photos"
    # The photo of its task is one of its photos (ADR 0028).
    expect(page).to have_css("section[aria-labelledby=photos] img", count: 1)
    attach_file "Nouvelle photo", file_fixture("plant.png").expand_path.to_s
    expect(page).to have_content("Photo ajoutée.")
    expect(page).to have_css("img[alt='Photo de Clim de la chambre']") # its face
    # The same gallery as a plant's: from a photo to the next, its date, its deletion.
    attach_file "Nouvelle photo", file_fixture("plant.png").expand_path.to_s
    expect(page).to have_css("section[aria-labelledby=photos] img", count: 3)
    first("section[aria-labelledby=photos] li a").click
    expect(page).to have_content("3 / 3")
    expect(page).to have_no_button("Utiliser comme photo de couverture")
    click_on "Plus ancienne"
    expect(page).to have_content("2 / 3")
    click_on "Modifier la date"
    within("dialog[open]") do
      fill_in "Date de la photo", with: Date.new(2026, 8, 3)
      click_on "Enregistrer la date"
    end
    expect(page).to have_content("Photo du 3 août 2026")
    click_on "Supprimer la photo"
    within("dialog") { click_on "Supprimer la photo" }
    expect(page).to have_content("1 / 2") # dated in August, it was the oldest
    click_on "← Clim de la chambre"
    expect(page).to have_css("section[aria-labelledby=photos] img", count: 2)

    within("nav[aria-label=\"Parties de l'équipement\"]") { click_on "Historique" } # the sheet's, not the app's
    expect(page).to have_content("par toi")
    click_on "Modifier"
    click_on "Supprimer l'équipement"
    within("dialog", text: "Ses tâches, leur historique et ses photos partent aussi.") do
      click_on "Supprimer l'équipement"
    end
    expect(page).to have_content("Équipement « Clim de la chambre » supprimé.")
    expect(page).to have_content("Aucun équipement pour l'instant")
  end
end
