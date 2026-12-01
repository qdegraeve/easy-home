require "rails_helper"

# Critical journey: a mistake of yesterday repaired from the agenda (UX review v3, "Annuler sur une ligne faite"),
# without going to the journal.
RSpec.describe "Agenda", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  # Wednesday November 18th 2026.
  around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

  it "undoes from Hier a task ticked by mistake yesterday: it is late again, gone from Hier" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    task = create(:task, household: user.households.sole, title: "Purger les radiateurs", template_key: nil,
                         recurrence_type: "once", recurrence_config: { "due_on" => "2026-11-17" })
    task.occurrences.create!(due_at: Date.new(2026, 11, 17).in_time_zone, status: :done, completed_by: user,
                             completed_at: Time.zone.parse("2026-11-17 18:00"))

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    find("summary", text: "Hier · 1 fait").click
    within("details#yesterday") { click_on "Annuler « Purger les radiateurs » du mar 17 nov." }
    within("dialog") { click_on "Retirer" }

    within("section[aria-labelledby=late]") { expect(page).to have_content("Purger les radiateurs") }
    expect(page).to have_no_css("details#yesterday")
  end
end
