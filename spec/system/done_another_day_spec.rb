require "rails_helper"

# Critical journey: a task done but not noted in time (see docs/tests.md). The arrow beside "Fait" opens a menu:
# "Fait hier" at once, or "Un autre jour…", the day chosen in a dialog; the next date comes from that day. The same for
# the waterings of a line.
RSpec.describe "Done another day", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 18:30")) { example.run } }

  def sign_in
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
  end

  it "notes a task done another day from the menu of its row, the next date counted from that day" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    Tasks::Add.new.call(household: user.households.sole,
                        params: { title: "Changer les draps", recurrence_type: "sliding", due_on: "2026-11-16",
                                  interval: "7", unit: "days" })
    sign_in
    open_section("Aujourd'hui")

    within("section[aria-labelledby=due-today]") { click_on "Autres jours : Changer les draps" }
    click_on "Fait un autre jour : Changer les draps"
    within("dialog[open]") { expect(page).to have_css("h1", text: "Fait quel jour ?") }
    expect(page).to have_no_css(":popover-open") # the menu closed under the dialog
    within("dialog[open]") do
      fill_in "Fait le", with: Date.new(2026, 11, 13)
      click_on "Valider"
    end

    expect(page).to have_content("Changer les draps noté.")
    expect(page).to have_no_css("dialog[open]")
    expect(page).to have_no_css("section[aria-labelledby=done-today]") # done on the 13th, not today
    visit agenda_day_path("2026-11-13")
    within("section[aria-labelledby=day-done]") { click_link "Changer les draps" }
    expect(page).to have_content("Prochaine fois : dans 4 j") # 7 days after the 13th
    expect(page).to have_content("Dernière fois : ven 13 nov.")
  end

  it "waters the plants of a line yesterday from the menu of Tout arroser" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    %w[Basilic Menthe].each do |name|
      create(:plant, :watered, household: user.households.sole, name:, interval_days: 3,
                               last_watered_at: Time.zone.parse("2026-11-12 08:00"))
    end
    sign_in
    open_section("Aujourd'hui")

    within("section[aria-labelledby=late]") do
      click_on "Autres jours : 2 arrosages"
      click_on "Fait hier : 2 arrosages"
    end

    expect(page).to have_content("2 arrosages notés.")
    expect(page).to have_no_css("section[aria-labelledby=late]")
    visit agenda_day_path("2026-11-15")
    within("section[aria-labelledby=day-done]") { expect(page).to have_content("Arrosé · par toi", count: 2) }
  end
end
