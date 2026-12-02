require "rails_helper"

# Critical journey: the history (UX review v3, "Organisation en trois onglets"): a search, accents aside, then the
# sheet of a task with its passages; a plant's own watering found by its name.
RSpec.describe "History", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-12-10 10:00")) { example.run } }

  it "finds the tasks of the pool and opens one on its passages, then a plant's watering by its name" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    household = user.households.sole
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    ph = create(:task, household:, subject: pool, title: "Mesurer le pH", template_key: nil, recurrence_type: "sliding",
                       recurrence_config: { "interval" => 1, "unit" => "weeks" })
    ph.occurrences.create!(due_at: Date.new(2026, 12, 7).in_time_zone, status: :done, completed_by: user,
                           completed_at: Time.zone.parse("2026-12-09 18:00"))
    create(:task, household:, title: "Changer les draps", template_key: nil, recurrence_type: "once",
                  recurrence_config: { "due_on" => "2026-12-20" })
    create(:plant, :watered, household:, name: "Pétunia")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_history
    expect(page).to have_content("Arrosage · 1 plante")

    fill_in "Chercher une tâche", with: "PISCINE"
    expect(page).to have_content("1 tâche")
    expect(page).to have_no_content("Changer les draps")
    expect(page).to have_no_content("Arrosage · 1 plante")
    click_on "Mesurer le pH"

    expect(page).to have_css("h1", text: "Mesurer le pH")
    within("section[aria-labelledby=task-passages]") do
      expect(page).to have_content(/mer 9 déc\. par toi\s+2 jours de retard/)
    end

    open_history
    fill_in "Chercher une tâche", with: "petunia"
    expect(page).to have_content("1 tâche")
    click_on "Arroser Pétunia"
    expect(page).to have_css("h1", text: "Pétunia")

    open_history
    within("nav[aria-label='Vues des tâches']") { click_on "Aujourd'hui" }
    expect(page).to have_css("h1", text: "Aujourd'hui")
  end
end
