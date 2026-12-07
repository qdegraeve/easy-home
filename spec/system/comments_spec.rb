require "rails_helper"

# Critical journey (docs/tests.md, ADR 0026): a comment with a photo written from the sheet of a task of a plant, seen
# on the plant ("via" the task) and in its photos; then edited in place and deleted.
RSpec.describe "Comments", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-12-07 10:00")) { example.run } }

  it "comments a task of a plant with a photo, seen on the plant and in its photos, then edits and deletes it" do
    user = create(:user, :with_household, name: "Léa", password: "passwordpassword")
    plant = create(:plant, :watered, household: user.households.sole, name: "Citronnier")
    create(:task, household: plant.household, subject: plant, template_key: nil, title: "Tailler",
                  recurrence_type: :once, recurrence_config: { "due_on" => "2026-12-08" })

    visit task_path(plant.tasks.find_by!(title: "Tailler"))
    fill_in "Ton adresse e-mail", with: user.email
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"

    expect(page).to have_css("h1", text: "Tailler")
    fill_in "Ton commentaire", with: "Vu des cochenilles sous les feuilles."
    attach_file "Photo jointe (facultative)", file_fixture("plant.png").expand_path.to_s
    expect(page).to have_content("plant.png") # chosen, shrunk, ready to go with the text
    click_on "Publier"
    expect(page).to have_content("Commentaire ajouté.")
    within("section[aria-labelledby=comments]") do
      expect(page).to have_content("Léa · à l'instant")
      expect(page).to have_content("Vu des cochenilles sous les feuilles.")
      expect(page).to have_css("img[alt='Photo jointe par Léa']")
    end
    expect(page).to have_field("Ton commentaire", with: "") # ready for the next one, without the photo just sent
    expect(page.evaluate_script("document.querySelector('#comment_photo').files.length")).to eq(0)
    expect(page).to have_no_content("plant.png")

    travel 2.hours
    click_link "Citronnier"
    click_on "Historique"
    within("section[aria-labelledby=comments]") do
      expect(page).to have_content("Léa · il y a environ 2 heures · via Tailler")
      expect(page).to have_content("Vu des cochenilles sous les feuilles.")
      click_on "Modifier"
      fill_in "Texte du commentaire", with: "Vu des cochenilles, traitées au savon noir."
      click_on "Enregistrer"
      expect(page).to have_content("Vu des cochenilles, traitées au savon noir.")
      expect(page).to have_content("modifié")
    end

    click_on "Photos"
    expect(page).to have_css("img[alt^='Photo du']", count: 1)

    click_on "Historique"
    within("section[aria-labelledby=comments]") { click_on "Supprimer" }
    within("dialog", text: "Supprimer ce commentaire ?") { click_on "Supprimer" }
    expect(page).to have_content("Commentaire supprimé.")
    expect(page).to have_content("Aucun commentaire pour l'instant.")
  end
end
