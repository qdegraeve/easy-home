require "rails_helper"

# Critical journey: a task done when needed (see docs/tests.md and docs/conception/equipements-et-taches.md): the salt
# of the dishwasher, under "Quand il le faut" on today's page, done from there and from the page of its equipment
# with the last time shown, undone, then turned into a monthly task that gets a due date.
RSpec.describe "Tasks done when needed", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  it "adds the salt when needed, does it from the dishwasher, undoes it, then makes it monthly" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    dishwasher = create(:equipment, household: user.households.sole, kind: "dishwasher", name: "Lave-vaisselle")

    visit equipment_path(dishwasher)
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    visit equipment_path(dishwasher)
    click_on "Ajouter une tâche"
    fill_in "Tâche", with: "Remettre du sel"
    choose "Quand il le faut", allow_label_click: true
    click_on "Ajouter la tâche"
    expect(page).to have_content(/Remettre du sel\s+Quand il le faut · jamais fait/)

    open_section("Aujourd'hui")
    within("section[aria-labelledby=on-demand]") { click_on "Marquer comme fait : Remettre du sel (Lave-vaisselle)" }
    expect(page).to have_content("Remettre du sel noté pour « Lave-vaisselle ».")
    within("section[aria-labelledby=done-today]") do
      click_on "Annuler « Remettre du sel · Lave-vaisselle » du lun 16 nov."
    end
    within("dialog", text: "de l'historique ?") { click_on "Retirer" }
    expect(page).to have_content("Remettre du sel annulé")

    visit equipment_path(dishwasher)
    click_on "Marquer comme fait : Remettre du sel"
    expect(page).to have_content("Remettre du sel noté pour « Lave-vaisselle ».")
    expect(page).to have_content("dernière fois : lun 16 nov.")

    open_section("Aujourd'hui")
    click_on "Annuler « Remettre du sel · Lave-vaisselle » du lun 16 nov."
    within("dialog", text: "de l'historique ?") { click_on "Retirer" }
    expect(page).to have_content("Remettre du sel annulé")

    visit equipment_path(dishwasher)
    click_link "Remettre du sel"
    click_on "Modifier"
    choose "Régulièrement", allow_label_click: true
    fill_in "Prochaine fois le", with: Date.new(2026, 12, 1)
    fill_in "Répétition", with: "1"
    select "mois", from: "Unité"
    click_on "Enregistrer"
    expect(page).to have_content("Prochaine fois : dans 15 j")
  end
end
