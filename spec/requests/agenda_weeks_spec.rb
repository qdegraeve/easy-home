require "rails_helper"

RSpec.describe "Agenda, week view", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  # Wednesday November 18th 2026: the week runs from Monday 16th to Sunday 22nd.
  around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

  let(:user) { create(:user, :with_household, name: "Léa") }
  let(:household) { user.households.sole }

  def task(title, due_on, subject: nil, **occurrence)
    task = create(:task, household:, subject:, title:, template_key: nil, recurrence_type: "once",
                         recurrence_config: { "due_on" => due_on })
    task.occurrences.create!(due_at: Date.parse(due_on).in_time_zone, **occurrence)
  end

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def days(page)
    page.css("ol[aria-labelledby=week-title] a")
  end

  # The chips of a day, [label, classes]: on a phone (hidden on a computer), or on a computer (shown by
  # md:line-clamp-2).
  def chips(page, date, computer: false)
    page.at_css("a#day-#{date}").css("span.truncate")
      .select { |chip| chip["class"].include?("md:line-clamp-2") == computer }
      .map { |chip| [ chip.text.squish, chip["class"] ] }
  end

  it "redirects a visitor to the sign in form" do
    get agenda_path

    expect(response).to redirect_to(new_session_path)
  end

  it "shows the week from Monday to Sunday, each day opening itself, today marked, with its view selected" do
    task("Purger les radiateurs", "2026-11-14")
    sign_in

    get agenda_path

    page = response.parsed_body
    expect(page.at_css("h1").text).to eq("Agenda")
    expect(page.at_css("#week-title").text.squish).to eq("Du 16 nov. au 22 nov.")
    expect(days(page).map { |day| day["href"] }).to eq((16..22).map { |day| agenda_day_path("2026-11-#{day}") })
    expect(days(page).map { |day| day.at_css("span").text.squish }.values_at(0, -1)).to eq([ "lun 16", "dim 22" ])
    expect(days(page)[2]["aria-current"]).to eq("date")
    expect(page.at_css("nav[aria-label=\"Vues de l'agenda\"] a[aria-current=page]").text).to eq("Semaine")
    expect(page.css("nav[aria-label=\"Vues de l'agenda\"] a").map(&:text)).to eq(%w[Semaine Mois])
    expect(page.at_css("#late-badge").text.squish).to eq("1 en retard")
    # Today's list is its own page, not under the week.
    expect(page.at_css("section[aria-labelledby=due-today]")).to be_nil
  end

  it "shows the tasks of each day as chips: late in red, done greyed, to do in its colour, probable dashed" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    task("Mesurer le pH", "2026-11-16", subject: pool)
    task("Sortir la poubelle", "2026-11-17", status: :done, completed_by: user,
                                             completed_at: Time.zone.parse("2026-11-17 19:00"))
    task("Changer les draps", "2026-11-18")
    create(:task, household:, title: "Laver la voiture", template_key: nil, recurrence_type: "sliding",
                  recurrence_config: { "interval" => 2, "unit" => "days" })
      .occurrences.create!(due_at: Date.new(2026, 11, 18).in_time_zone)
    sign_in

    get agenda_path

    page = response.parsed_body
    expect(chips(page, "2026-11-16").map(&:first)).to eq([ "Mesurer le pH" ])
    expect(chips(page, "2026-11-16").sole.last).to include("bg-danger text-white")
    expect(chips(page, "2026-11-17").sole.last).to include("line-through")
    expect(chips(page, "2026-11-18").map(&:first)).to eq([ "Changer les draps", "Laver la voiture" ])
    expect(chips(page, "2026-11-18").first.last).to include("bg-waste-soft")
    expect(chips(page, "2026-11-20").sole.first).to eq("Laver la voiture")
    expect(chips(page, "2026-11-20").sole.last).to include("border-dashed")
    expect(page.at_css("a#day-2026-11-16")["aria-label"])
      .to eq("lundi 16 novembre, en retard ou non fait, à ne pas rater")
  end

  it "shows 4 chips on a phone and 6 on a computer, then how many more" do
    8.times { |index| task("Tâche #{index + 1}", "2026-11-19") }
    sign_in

    get agenda_path

    page = response.parsed_body
    expect(chips(page, "2026-11-19").map(&:last)).to match([ include("md:hidden") ] * 4)
    expect(chips(page, "2026-11-19", computer: true).map(&:last)).to match([ include("hidden") ] * 6)
    expect(page.at_css("a#day-2026-11-19").css("span:not(.truncate)").map { |more| more.text.squish }.last(2))
      .to eq(%w[+4 +2])
  end

  it "names on a computer each plant to water, grouped on a phone" do
    %w[Ficus Basilic].each do |name|
      create(:plant, :watered, household:, name:, interval_days: 3, last_watered_at: Time.zone.parse("2026-11-16"))
    end
    sign_in

    get agenda_path

    page = response.parsed_body
    expect(chips(page, "2026-11-19").map(&:first)).to eq([ "Arroser 2" ])
    expect(chips(page, "2026-11-19", computer: true).map(&:first)).to eq(%w[Ficus Basilic])
  end

  it "shows on a computer the chosen day in a panel over the week, closed by default, never in the Android app" do
    task("Changer les draps", "2026-11-20")
    sign_in

    get agenda_path

    page = response.parsed_body
    aggregate_failures do
      expect(page.at_css("section#selected-day")).to be_nil
      expect(page.at_css("[data-controller=agenda-panel]")["data-agenda-panel-close-url-value"]).to be_nil
      expect(page.at_css("meta[name=view-transition]")["content"]).to eq("same-origin")
      expect(page.at_css("a#day-2026-11-20")["data-modal-link-inline-url-value"])
        .to eq(agenda_path(week: "2026-11-20", day: "2026-11-20"))
    end

    get agenda_path(week: "2026-11-20", day: "2026-11-20")

    page = response.parsed_body
    aggregate_failures do
      day = page.at_css("section#selected-day")
      expect(day.at_css("h2").text.squish).to eq("Vendredi 20 novembre")
      expect(day.at_css("section[aria-labelledby=day-planned]").text).to include("Changer les draps")
      expect(day.at_css("a[aria-label=Fermer]")["href"]).to eq(agenda_path(week: "2026-11-16"))
      expect(page.at_css("[data-controller=agenda-panel]")["data-agenda-panel-close-url-value"])
        .to eq(agenda_path(week: "2026-11-16"))
      expect(page.at_css("a#day-2026-11-20")["class"]).to include("md:ring-action")
    end

    # A day out of the week: no panel.
    get agenda_path(week: "2026-11-25", day: "2026-11-20")
    expect(response.parsed_body.at_css("section#selected-day")).to be_nil

    get agenda_path(week: "2026-11-20", day: "2026-11-20"),
        headers: { "User-Agent" => "Hotwire Native Android; Turbo Native Android" }
    page = response.parsed_body
    expect([ page.at_css("section#selected-day"), page.at_css("meta[name=view-transition]") ]).to eq([ nil, nil ])
  end

  it "goes from week to week, and keeps the current week for a date it cannot read" do
    sign_in

    get agenda_path(week: "2026-11-25")

    page = response.parsed_body
    expect(page.at_css("#week-title").text.squish).to eq("Du 23 nov. au 29 nov.")
    expect(page.at_css("a[aria-label='Semaine précédente']")["href"]).to eq(agenda_path(week: "2026-11-16"))
    expect(page.at_css("a[aria-label='Semaine suivante']")["href"]).to eq(agenda_path(week: "2026-11-30"))
    # In place, the week in the URL: no screen stacked in the Android app on each tap.
    arrows_and_views = page.css("a[aria-label^='Semaine'], nav[aria-label=\"Vues de l'agenda\"] a")
    expect(arrows_and_views.map { |link| link["data-turbo-action"] }).to eq(%w[replace] * 4)

    %w[nope 2026-02-31 9999-01-01].each do |week|
      get agenda_path(week:)

      expect(response.parsed_body.at_css("#week-title").text.squish).to eq("Du 16 nov. au 22 nov.")
    end
  end

  it "shows a guest only what is opened to them" do
    ficus = create(:plant, household:, name: "Ficus")
    pool = create(:equipment, household:, name: "Piscine")
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}" ] })
    task("Tailler le ficus", "2026-11-19", subject: ficus)
    task("Mesurer le pH", "2026-11-19", subject: pool)
    task("Brosser", "2026-11-16", subject: pool)
    sign_in(guest.user)

    get agenda_path

    page = response.parsed_body
    expect(chips(page, "2026-11-19").map(&:first)).to eq([ "Tailler le ficus" ])
    expect(chips(page, "2026-11-16")).to be_empty
    expect(page.at_css("#late-badge")).to be_nil
  end
end
