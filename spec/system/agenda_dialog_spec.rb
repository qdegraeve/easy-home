require "rails_helper"

# Critical journey: on a computer, a day of the month and what is late open in a dialog over the agenda (UX review v3,
# decisions of December 1st), closed by a click outside; an action in it closes it and refreshes the agenda behind. A
# day of the week opens below the week instead (desktop mockups), which stays in view.
RSpec.describe "Agenda on a computer", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  # Wednesday November 18th 2026.
  around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

  # A computer: the window is resized once the browser is up, back to the phone of the other specs afterwards.
  after { page.current_window.resize_to(390, 844) }

  it "reads the month at a glance, opens a day in a dialog, closes it outside, then does what is late from the badge" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    household = user.households.sole
    { "Changer les draps" => "2026-11-20", "Purger les radiateurs" => "2026-11-16" }.each do |title, due_on|
      task = create(:task, household:, title:, template_key: nil, recurrence_type: "once",
                           recurrence_config: { "due_on" => due_on })
      task.occurrences.create!(due_at: Date.parse(due_on).in_time_zone)
    end

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("h1", text: "Aujourd'hui")
    visit agenda_month_path
    page.current_window.resize_to(1280, 900)
    within("a#day-2026-11-20") { expect(page).to have_content("Changer les draps") }

    find("a#day-2026-11-20").click
    within("dialog#modal-dialog[open]") do
      expect(page).to have_css("h1", text: "Vendredi 20 novembre")
      expect(page).to have_content("Changer les draps")
    end
    # The backdrop is the dialog itself: a click in a corner of the page lands on it.
    page.driver.browser.mouse.click(x: 5, y: 5)
    expect(page).to have_no_css("dialog#modal-dialog[open]")
    expect(page).to have_css("#month-title", text: "Novembre 2026")

    # Closed by Escape and by its button too.
    find("a#day-2026-11-20").click
    expect(page).to have_css("dialog#modal-dialog[open]")
    find("dialog#modal-dialog[open]").send_keys(:escape)
    expect(page).to have_no_css("dialog#modal-dialog[open]")
    find("a#day-2026-11-20").click
    within("dialog#modal-dialog[open]") { click_on "Fermer" }
    expect(page).to have_no_css("dialog#modal-dialog[open]")

    find("#late-badge", text: "1 en retard").click
    within("dialog#modal-dialog[open]") { click_on "Marquer comme fait : Purger les radiateurs" }
    expect(page).to have_no_css("dialog#modal-dialog[open]")
    expect(page).to have_content("Purger les radiateurs noté.")
    expect(page).to have_no_css("#late-badge")
    expect(page).to have_css("#month-title", text: "Novembre 2026")
  end

  it "opens a day of the week in a panel over it, does a task there, switches days and closes it as a dialog" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    task = create(:task, household: user.households.sole, title: "Purger les radiateurs", template_key: nil,
                         recurrence_type: "once", recurrence_config: { "due_on" => "2026-11-17" })
    task.occurrences.create!(due_at: Date.new(2026, 11, 17).in_time_zone)

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("h1", text: "Aujourd'hui")
    page.current_window.resize_to(1280, 900)
    go_to_tab("Agenda")
    expect(page).to have_css("#week-title", text: "Du 16 nov. au 22 nov.")
    expect(page).to have_no_css("#selected-day")

    find("a#day-2026-11-17").click
    expect(page).to have_css("#selected-day h2", text: "Mardi 17 novembre")
    expect(page).to have_no_css("dialog#modal-dialog[open]")
    expect(page).to have_current_path(agenda_path(week: "2026-11-17", day: "2026-11-17"))

    within("#selected-day") { click_on "Marquer comme fait : Purger les radiateurs" }
    expect(page).to have_content("Purger les radiateurs noté.")
    # Still on that day, emptied: done today, the task is on today's column now.
    within("#selected-day") do
      expect(page).to have_css("h2", text: "Mardi 17 novembre")
      expect(page).to have_no_css("#day-due")
    end
    within("a#day-2026-11-18") { expect(page).to have_content("Purger les radiateurs") }

    # A click on another day shows it instead; a click beside the panel closes it, as a dialog.
    find("a#day-2026-11-18").click
    expect(page).to have_css("#selected-day h2", text: "Mercredi 18 novembre")
    find("#week-title").click
    expect(page).to have_no_css("#selected-day")
    expect(page).to have_current_path(agenda_path(week: "2026-11-16"))

    # Escape and its X close it too.
    find("a#day-2026-11-19").click
    expect(page).to have_css("#selected-day h2", text: "Jeudi 19 novembre")
    find("body").send_keys(:escape)
    expect(page).to have_no_css("#selected-day")
    find("a#day-2026-11-19").click
    within("#selected-day") { click_on "Fermer" }
    expect(page).to have_no_css("#selected-day")
  end
end
