require "rails_helper"

# Critical journey: adding a task from a day of the agenda (UX review v3): the form opens on that day, "Pour" picks the
# pool, and once added the week shows it on its day; from Tâches, back to Tâches.
RSpec.describe "Add a task", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  # Thursday December 10th 2026.
  around { |example| travel_to(Time.zone.parse("2026-12-10 10:00")) { example.run } }

  it "adds a task of the pool on Saturday from the agenda, then one of the house from Tâches" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    create(:equipment, household: user.households.sole, name: "Piscine", kind: "pool")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_agenda
    find("a#day-2026-12-12").click
    click_on "Ajouter le sam 12 déc."

    expect(page).to have_css("h1", text: "Ajouter une tâche")
    select "Piscine", from: "Pour"
    # The form of the pool itself, its suggestions (the old form shows the choice at once).
    expect(page).to have_link("Mesurer le pH et le chlore")
    expect(page).to have_select("Pour", selected: "Piscine")
    fill_in "Tâche", with: "Vider le panier du skimmer"
    choose "Une fois", allow_label_click: true
    expect(page).to have_field("Date", with: "2026-12-12")
    click_on "Ajouter la tâche"

    expect(page).to have_content("Tâche « Vider le panier du skimmer » ajoutée.")
    expect(page).to have_css("#week-title", text: "Du 7 déc. au 13 déc.")
    within("a#day-2026-12-12") { expect(page).to have_content("Vider le panier du skimmer") }

    open_section("Aujourd'hui")
    click_on "Ajouter une tâche"
    expect(page).to have_select("Pour", selected: "La maison")
    fill_in "Tâche", with: "Changer les draps"
    choose "Une fois", allow_label_click: true
    click_on "Ajouter la tâche"

    expect(page).to have_css("h1", text: "Aujourd'hui")
    within("section[aria-labelledby=due-today]") { expect(page).to have_content("Changer les draps") }
  end
end
