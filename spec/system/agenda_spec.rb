require "rails_helper"

# Critical journeys of the agenda (UX review v3, decisions of December 1st): a day opened from the week, a mistake of
# yesterday repaired there without going to the journal; the week read apart from today; the month view.
RSpec.describe "Agenda", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  # Wednesday November 18th 2026.
  around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

  it "opens yesterday over the week and undoes a task ticked by mistake: it is late again, behind the badge" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    task = create(:task, household: user.households.sole, title: "Purger les radiateurs", template_key: nil,
                         recurrence_type: "once", recurrence_config: { "due_on" => "2026-11-17" })
    task.occurrences.create!(due_at: Date.new(2026, 11, 17).in_time_zone, status: :done, completed_by: user,
                             completed_at: Time.zone.parse("2026-11-17 18:00"))

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_agenda
    find("a#day-2026-11-17").click
    # A sheet over the week, which stays where it was.
    within("dialog#modal-dialog[open]") do
      expect(page).to have_css("h1", text: "Mardi 17 novembre")
      within("section[aria-labelledby=day-done]") { click_on "Annuler « Purger les radiateurs » du mar 17 nov." }
    end
    within("dialog#confirm-dialog") { click_on "Retirer" }

    # Back on the week, refreshed: late again.
    expect(page).to have_no_css("dialog#modal-dialog[open]")
    expect(page).to have_css("#late-badge", text: /1\s+en retard/)
    find("a#day-2026-11-17").click
    within("dialog#modal-dialog[open]") do
      within("section[aria-labelledby=day-due]") { expect(page).to have_content("Purger les radiateurs") }
      expect(page).to have_no_css("section[aria-labelledby=day-done]")
    end
  end

  it "reads the week in chips apart from today, goes to the next week, then switches to the month and back" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    bins = create(:task, household: user.households.sole, title: "Sortir la poubelle jaune", template_key: nil,
                         recurrence_type: "fixed",
                         recurrence_config: { "anchor_on" => "2026-11-18", "interval" => 1, "unit" => "weeks" })
    bins.occurrences.create!(due_at: Date.new(2026, 11, 18).in_time_zone)

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Aujourd'hui")
    within("section[aria-labelledby=due-today]") { expect(page).to have_content("Sortir la poubelle jaune") }
    open_agenda

    within("a#day-2026-11-18") { expect(page).to have_content("Sortir la poubelle jaune") }
    expect(page).to have_no_css("section[aria-labelledby=due-today]")
    click_on "Semaine suivante"
    expect(page).to have_css("#week-title", text: "Du 23 nov. au 29 nov.")
    within("a#day-2026-11-25") { expect(page).to have_content("Sortir la poubelle jaune") }
    within("nav[aria-label=\"Vues de l'agenda\"]") { click_on "Mois" }
    expect(page).to have_css("#month-title", text: "Novembre 2026")
    within("nav[aria-label=\"Vues de l'agenda\"]") { click_on "Semaine" }
    expect(page).to have_css("#week-title", text: "Du 16 nov. au 22 nov.")
  end

  it "switches to the month view, goes to the next month, touches a day, closes it, then opens the task planned on it" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    bins = create(:task, household: user.households.sole, title: "Sortir la poubelle", template_key: nil,
                         recurrence_type: "fixed",
                         recurrence_config: { "anchor_on" => "2026-11-24", "interval" => 2, "unit" => "weeks" })
    bins.occurrences.create!(due_at: Date.new(2026, 11, 24).in_time_zone)

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_agenda
    within("nav[aria-label=\"Vues de l'agenda\"]") { click_on "Mois" }
    expect(page).to have_css("#month-title", text: "Novembre 2026")
    click_on "Mois suivant : décembre 2026"
    expect(page).to have_css("#month-title", text: "Décembre 2026")
    find("a#day-2026-12-08").click

    # A sheet over the month, closed by a click beside it (the backdrop is the dialog itself).
    expect(page).to have_css("dialog#modal-dialog[open] h1", text: "Mardi 8 décembre")
    page.driver.browser.mouse.click(x: 5, y: 5)
    expect(page).to have_no_css("dialog#modal-dialog[open]")
    expect(page).to have_css("#month-title", text: "Décembre 2026")
    find("a#day-2026-12-08").click
    within("dialog#modal-dialog[open]") do
      expect(page).to have_content("Dans 20 jours")
      within("section[aria-labelledby=day-planned]") { click_on "Sortir la poubelle" }
    end
    expect(page).to have_css("h1", text: "Sortir la poubelle")
  end
end
