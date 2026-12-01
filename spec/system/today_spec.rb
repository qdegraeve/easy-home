require "rails_helper"

# Critical journey: the waterings of the day on a single line, done in one tap, undone, then detailed by location
# (see docs/tests.md).
RSpec.describe "Today", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 18:30")) { example.run } }

  it "waters all the plants of the day in one tap, undoes it, then waters only the checked ones" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    household = user.households.sole
    terrace = create(:location, household:, name: "Terrasse")
    plant = ->(name, location: nil, watered: "2026-11-12 08:00") do
      create(
        :plant,
        :watered,
        household:,
        name:,
        location:,
        interval_days: 3,
        last_watered_at: Time.zone.parse(watered)
      )
    end
    plant.call("Basilic", location: terrace)
    plant.call("Menthe", location: terrace)
    plant.call("Aloe")
    plant.call("Cactus", watered: "2026-11-15 08:00")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"

    # Nothing today; the three waterings late behind the red badge, on one line, where they are.
    expect(page).to have_css("h2#due-today", text: "Rien à faire aujourd'hui.")
    click_on "3 en retard"
    expect(page).to have_content("En retard · 3")
    expect(page).to have_content("Terrasse 2 · sans emplacement 1")
    expect(page).to have_no_button("J'ai arrosé : Basilic")

    click_on "Tout arroser : 3 plantes"
    expect(page).to have_content("3 arrosages notés.")
    expect(page).to have_no_css("#late-badge")

    # A wrong tap is repaired on the spot.
    within("[data-controller=toast]") { click_on "Annuler" }
    expect(page).to have_content("3 annulés, prochaines échéances recalculées.")
    expect(page).to have_css("#late-badge", text: "3 en retard")

    # The detail: everything checked, uncheck the one not watered.
    click_on "3 en retard"
    within("[aria-labelledby=late]") { click_on "Arroser" }
    expect(page).to have_css("h1", text: "Arroser 3 plantes")
    within("section", text: "Terrasse") { uncheck "Menthe" }
    click_on "Valider les arrosages cochés"

    expect(page).to have_content("2 arrosages notés.")
    expect(page).to have_css("#late-badge", text: "1 en retard")
    # What was done stays in view, with who did it.
    within("section[aria-labelledby=done-today]") { expect(page).to have_content("Arrosé · par toi", count: 2) }

    # A single completion, from what is late, can be undone from its toast too.
    click_on "1 en retard"
    click_on "J'ai arrosé : Menthe"
    expect(page).to have_css("#late-nothing", text: "Plus rien en retard.")
    within("[data-controller=toast]") { click_on "Annuler" }
    expect(page).to have_content("Annulé, prochaine échéance recalculée.")
    expect(page).to have_button("J'ai arrosé : Menthe")

    # Undone from "Fait aujourd'hui" too, always in view under the week.
    click_on "← Agenda"
    within("section[aria-labelledby=done-today]") { click_on "Annuler « Arrosage · Aloe » du lun 16 nov." }
    within("dialog", text: "du journal ?") { click_on "Retirer" }
    expect(page).to have_css("section[aria-labelledby=done-today]", text: "Fait aujourd'hui · 1")
    expect(page).to have_css("#late-badge", text: "2 en retard")
  end
end
