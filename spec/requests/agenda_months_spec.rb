require "rails_helper"

RSpec.describe "Agenda, month view", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  # Thursday December 10th 2026.
  around { |example| travel_to(Time.zone.parse("2026-12-10 10:00")) { example.run } }

  let(:user) { create(:user, :with_household, name: "Léa") }
  let(:household) { user.households.first }

  def task(title, type, config, due_on: nil, **attributes)
    created = create(:task, household:, title:, template_key: nil, recurrence_type: type,
                            recurrence_config: config, **attributes)
    created.occurrences.create!(due_at: Date.parse(due_on).in_time_zone) if due_on
    created
  end

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def cell(page, date)
    page.at_css("a#day-#{date}")
  end

  def detail_rows(page)
    page.css("#day-detail li").map { |row| row.text.squish }
  end

  it "redirects a visitor to the sign in form" do
    get agenda_month_path

    expect(response).to redirect_to(new_session_path)
  end

  it "shows the current month from Monday to Sunday, today marked and detailed, with its view selected" do
    sign_in

    get agenda_month_path

    page = response.parsed_body
    expect(page.at_css("#month-title").text).to eq("Décembre 2026")
    days = page.css("table a").map { |link| link["id"].delete_prefix("day-") }
    expect([ days.first, days.last, days.size ]).to eq([ "2026-11-30", "2027-01-03", 35 ])
    expect(cell(page, "2026-12-10")["aria-current"]).to eq("date")
    expect(page.at_css("#day-title").text.squish).to eq("Jeudi 10 décembre · aujourd'hui")
    expect(page.at_css("nav[aria-label=\"Vues de l'agenda\"] a[aria-current=page]").text).to eq("Mois")
  end

  it "marks the past days done or missed, and the days ahead with a dot per domain, outlined when probable" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    bins = task("Sortir la poubelle", "fixed", { "anchor_on" => "2026-12-15", "interval" => 1, "unit" => "weeks" },
                due_on: "2026-12-15", importance: :critical)
    bins.occurrences.create!(due_at: Date.new(2026, 12, 8).in_time_zone, status: :missed,
                             completed_at: Time.zone.parse("2026-12-09 02:00"))
    ph = task("Mesurer le pH", "sliding", { "interval" => 1, "unit" => "weeks" }, due_on: "2026-12-14", subject: pool)
    ph.occurrences.create!(due_at: Date.new(2026, 12, 7).in_time_zone, status: :done, completed_by: user,
                           completed_at: Time.zone.parse("2026-12-07 18:10"))
    sign_in

    get agenda_month_path

    page = response.parsed_body
    expect(cell(page, "2026-12-07")["aria-label"]).to eq("lundi 7 décembre, tout fait")
    expect(cell(page, "2026-12-08")["aria-label"]).to eq("mardi 8 décembre, non fait, à ne pas rater")
    expect(cell(page, "2026-12-08").at_css(".ring-alert")).to be_present
    expect(cell(page, "2026-12-14")["aria-label"]).to eq("lundi 14 décembre, 1 chose prévue")
    expect(cell(page, "2026-12-10")["aria-label"]).to eq("jeudi 10 décembre, affiché")
    expect(cell(page, "2026-12-14").at_css(".bg-pool")).to be_present
    expect(cell(page, "2026-12-21").at_css(".border-pool")).to be_present # probable
    expect(cell(page, "2026-12-22").at_css(".bg-waste")).to be_present # certain
  end

  it "details a past day: who did what and when, what was missed, and the history" do
    plants = %w[Basilic Ficus].map { |name| create(:plant, household:, name:) }
    plants.each do |plant|
      watering = create(:task, household:, subject: plant)
      watering.occurrences.create!(due_at: Date.new(2026, 12, 3).in_time_zone, status: :done, completed_by: user,
                                   completed_at: Time.zone.parse("2026-12-03 18:10"))
    end
    bins = task("Sortir la poubelle grise", "once", { "due_on" => "2026-12-03" }, importance: :critical)
    bins.occurrences.create!(due_at: Date.new(2026, 12, 3).in_time_zone, status: :missed,
                             completed_at: Time.zone.parse("2026-12-04 02:00"))
    sign_in

    get agenda_month_path(month: "2026-12", day: "2026-12-03")

    page = response.parsed_body
    expect(page.at_css("#day-title").text.squish).to eq("Jeudi 3 décembre · il y a 7 jours")
    expect(detail_rows(page)).to eq([ "Sortir la poubelle grise Non fait · à ne pas rater",
                                      "L Arroser · 2 plantes par Léa · Basilic et Ficus" ])
    expect(page.at_css("#day-detail a[href='#{plants_path}']")).to be_present
    expect(page.at_css("#day-detail a[href='#{journal_path}']")).to be_present
  end

  it "separates the waterings by who did them, the rain apart, each alone with its time and sheet" do
    nina = create(:user, name: "Nina")
    create(:household_member, household:, user: nina)
    [ [ "Basilic", user, :manual ], [ "Ficus", nina, :manual ], [ "Menthe", nil, :rain ] ].each do |name, by, source|
      watering = create(:task, household:, subject: create(:plant, household:, name:))
      watering.occurrences.create!(due_at: Date.new(2026, 12, 3).in_time_zone, status: :done, completed_by: by,
                                   source:, completed_at: Time.zone.parse("2026-12-03 07:05"))
    end
    sign_in

    get agenda_month_path(month: "2026-12", day: "2026-12-03")

    page = response.parsed_body
    expect(detail_rows(page)).to contain_exactly(
      "L Arroser Basilic par Léa à 7 h 05",
      "N Arroser Ficus par Nina à 7 h 05",
      "Arroser Menthe arrosé par la pluie"
    )
    expect(page.css("#day-detail a").map { |link| link["href"] }).not_to include(plants_path)
  end

  it "marks a past day still late, or only postponed, and counts the domains beyond three" do
    task("Purger les radiateurs", "once", { "due_on" => "2026-12-04" }, due_on: "2026-12-04")
    moved = task("Changer l'ampoule", "once", { "due_on" => "2026-12-05" }, due_on: "2026-12-06")
    moved.occurrences.create!(due_at: Date.new(2026, 12, 5).in_time_zone, status: :postponed,
                              completed_at: Time.zone.parse("2026-12-05 20:00"))
    subjects = [ nil, create(:plant, household:), create(:equipment, household:, kind: "pool"),
                 create(:equipment, household:, kind: "dishwasher") ]
    subjects.each_with_index do |subject, index|
      task("Tâche #{index}", "once", { "due_on" => "2026-12-20" }, due_on: "2026-12-20", subject:)
    end
    sign_in

    get agenda_month_path(month: "2026-12", day: "2026-12-05")

    page = response.parsed_body
    expect(cell(page, "2026-12-04")["aria-label"]).to eq("vendredi 4 décembre, non fait")
    expect(cell(page, "2026-12-04").at_css(".ring-field")).to be_present
    expect(cell(page, "2026-12-05")["aria-label"]).to eq("samedi 5 décembre, affiché")
    expect(detail_rows(page)).to eq([ "Changer l'ampoule Reporté" ])
    expect(cell(page, "2026-12-20").text.squish).to eq("20 +1")
  end

  it "details a day ahead: the rhythm of what is planned, and what is only probable" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    task("Nettoyer le skimmer", "fixed", { "anchor_on" => "2026-12-12", "interval" => 1, "unit" => "weeks" },
         due_on: "2026-12-12", subject: pool)
    task("Changer les draps", "sliding", { "interval" => 1, "unit" => "weeks" }, due_on: "2026-12-05")
    sign_in

    get agenda_month_path(month: "2026-12", day: "2026-12-17")

    expect(detail_rows(response.parsed_body)).to eq([ "Changer les draps Prévu si fait à temps" ])

    get agenda_month_path(month: "2026-12", day: "2026-12-12")

    expect(detail_rows(response.parsed_body)).to eq([ "Nettoyer le skimmer Piscine · Chaque semaine, le samedi" ])
    expect(response.parsed_body.text).not_to include("Voir tout l'historique")
  end

  it "goes from month to month, and ignores a month or day it cannot read" do
    sign_in

    get agenda_month_path(month: "2027-01")

    page = response.parsed_body
    expect(page.at_css("#month-title").text).to eq("Janvier 2027")
    expect(page.at_css("a[aria-label='Mois précédent : décembre 2026']")["href"])
      .to eq(agenda_month_path(month: "2026-12"))
    expect(page.at_css("#day-detail")).to be_nil

    # A day of the weeks around the month is shown too; one further away is not.
    get agenda_month_path(month: "2027-01", day: "2026-12-28")

    expect(response.parsed_body.at_css("#day-title").text.squish).to start_with("Lundi 28 décembre")

    get agenda_month_path(month: "2027-01", day: "2026-12-10")

    expect(response.parsed_body.at_css("#day-detail")).to be_nil

    get agenda_month_path(month: "2027-13", day: "nope")

    expect(response.parsed_body.at_css("#month-title").text).to eq("Décembre 2026")
  end

  it "shows a guest only what is opened to them" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    task("Mesurer le pH", "once", { "due_on" => "2026-12-10" }, due_on: "2026-12-10", subject: pool)
    task("Sortir la poubelle", "once", { "due_on" => "2026-12-10" }, due_on: "2026-12-10")
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Equipment:#{pool.id}" ] })
    sign_in(guest.user)

    get agenda_month_path

    expect(detail_rows(response.parsed_body)).to eq([ "Mesurer le pH Piscine · Une fois" ])
  end
end
