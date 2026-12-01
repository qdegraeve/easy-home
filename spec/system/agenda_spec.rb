require "rails_helper"

# Critical journeys of the agenda (UX review v3, decisions of December 1st): a day opened from the week, a mistake of
# yesterday repaired there without going to the journal; the tasks view; the month view.
RSpec.describe "Agenda", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  # Wednesday November 18th 2026.
  around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

  it "opens yesterday from the week and undoes a task ticked by mistake: it is late again, behind the badge" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    task = create(:task, household: user.households.sole, title: "Purger les radiateurs", template_key: nil,
                         recurrence_type: "once", recurrence_config: { "due_on" => "2026-11-17" })
    task.occurrences.create!(due_at: Date.new(2026, 11, 17).in_time_zone, status: :done, completed_by: user,
                             completed_at: Time.zone.parse("2026-11-17 18:00"))

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    find("a#day-2026-11-17").click
    expect(page).to have_css("h1", text: "Mardi 17 novembre")
    within("section[aria-labelledby=day-closed]") { click_on "Annuler « Purger les radiateurs » du mar 17 nov." }
    within("dialog") { click_on "Retirer" }

    # Back on the day: still to do, late.
    within("section[aria-labelledby=day-due]") { expect(page).to have_content("Purger les radiateurs") }
    expect(page).to have_no_css("section[aria-labelledby=day-closed]")
    click_on "← Agenda"
    expect(page).to have_css("#late-badge", text: "1 en retard")
  end

  it "switches to the tasks view, filters an equipment, does a task done when needed, then back to the week" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    household = user.households.sole
    dishwasher = create(:equipment, household:, name: "Lave-vaisselle")
    create(:task, household:, subject: dishwasher, title: "Remettre du sel", template_key: nil,
                  recurrence_type: "on_demand", recurrence_config: {})
    bin = create(:task, household:, title: "Sortir la poubelle jaune", template_key: nil, recurrence_type: "once",
                        recurrence_config: { "due_on" => "2026-11-18" })
    bin.occurrences.create!(due_at: Date.new(2026, 11, 18).in_time_zone)

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    within("nav[aria-label=\"Vues de l'agenda\"]") { click_on "Tâches" }
    within("#task-filters") { click_on "Lave-vaisselle" }

    expect(page).to have_css("h2", text: "Lave-vaisselle · 1")
    expect(page).to have_no_content("Sortir la poubelle jaune")
    click_on "Marquer comme fait : Remettre du sel (Lave-vaisselle)"
    within("section[aria-labelledby='group-equipment-#{dishwasher.id}']") do
      expect(page).to have_content("Fait aujourd'hui")
    end
    # Back on the same filter after "Fait".
    within("#task-filters") { expect(page).to have_css("a[aria-current=page]", text: "Lave-vaisselle") }
    expect(page).to have_no_content("Sortir la poubelle jaune")
    within("nav[aria-label=\"Vues de l'agenda\"]") { click_on "Semaine" }
    within("section[aria-labelledby=due-today]") { expect(page).to have_content("Sortir la poubelle jaune") }
  end

  it "switches to the month view, goes to the next month, touches a day, then opens the task planned on it" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    bins = create(:task, household: user.households.sole, title: "Sortir la poubelle", template_key: nil,
                         recurrence_type: "fixed",
                         recurrence_config: { "anchor_on" => "2026-11-24", "interval" => 2, "unit" => "weeks" })
    bins.occurrences.create!(due_at: Date.new(2026, 11, 24).in_time_zone)

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    within("nav[aria-label=\"Vues de l'agenda\"]") { click_on "Mois" }
    expect(page).to have_css("#month-title", text: "Novembre 2026")
    click_on "Mois suivant : décembre 2026"
    expect(page).to have_css("#month-title", text: "Décembre 2026")
    find("a#day-2026-12-08").click

    expect(page).to have_css("h1", text: "Mardi 8 décembre")
    expect(page).to have_content("Dans 20 jours")
    within("section[aria-labelledby=day-planned]") { click_on "Sortir la poubelle" }
    expect(page).to have_css("[data-screen-title]", text: "Sortir la poubelle")
  end
end
