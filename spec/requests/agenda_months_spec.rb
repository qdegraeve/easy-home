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

  # The chips of a day on a computer: [label, classes and ink].
  def chips(page, date)
    cell(page, date).css("> span.md\\:grid [data-ink]")
      .map { |chip| [ chip.text.squish, "#{chip['class']} #{chip['data-ink']}" ] }
  end

  # Its dots, on a phone.
  def dots(page, date)
    cell(page, date).css("> span.md\\:hidden [data-ink]").map { |dot| dot["data-ink"] }
  end

  def chip(page, date, label)
    chips(page, date).find { |text, _| text == label }&.last
  end

  it "redirects a visitor to the sign in form" do
    get agenda_month_path

    expect(response).to redirect_to(new_session_path)
  end

  it "shows the current month from Monday to Sunday, today marked, each day opening itself, with its view selected" do
    sign_in

    get agenda_month_path

    page = response.parsed_body
    expect(page.at_css("#month-title").text).to eq("Décembre 2026")
    days = page.css("table a")
    expect(days.map { |link| link["id"].delete_prefix("day-") }.values_at(0, -1)).to eq(%w[2026-11-30 2027-01-03])
    expect(days.size).to eq(35)
    expect(days.first["href"]).to eq(agenda_month_path(month: "2026-12", day: "2026-11-30"))
    expect(days.first["data-modal-link-dialog-url-value"]).to eq(agenda_day_path("2026-11-30"))
    expect(cell(page, "2026-12-10")["aria-current"]).to eq("date")
    expect(page.at_css("nav[aria-label=\"Vues de l'agenda\"] a[aria-current=page]").text).to eq("Mois")
    expect(page.at_css("#late-badge")).to be_nil
  end

  it "shows the tasks of each day as chips: late in red, done or missed greyed, to do in its colour, probable dashed" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    bins = task("Sortir la poubelle", "fixed", { "anchor_on" => "2026-12-15", "interval" => 1, "unit" => "weeks" },
                due_on: "2026-12-15", importance: :critical)
    bins.occurrences.create!(due_at: Date.new(2026, 12, 8).in_time_zone, status: :missed,
                             completed_at: Time.zone.parse("2026-12-09 02:00"))
    ph = task("Mesurer le pH", "sliding", { "interval" => 1, "unit" => "weeks" }, due_on: "2026-12-14", subject: pool)
    ph.occurrences.create!(due_at: Date.new(2026, 12, 7).in_time_zone, status: :done, completed_by: user,
                           completed_at: Time.zone.parse("2026-12-07 18:10"))
    plant = create(:plant, household:)
    watering = create(:task, household:, subject: plant, title: "Arrosage")
    watering.occurrences.create!(due_at: Date.new(2026, 12, 2).in_time_zone, status: :missed,
                                 completed_at: Time.zone.parse("2026-12-04 02:00"))
    watering.occurrences.create!(due_at: Date.new(2026, 12, 5).in_time_zone, status: :done, completed_by: user,
                                 completed_at: Time.zone.parse("2026-12-03 18:00"))
    task("Purger les radiateurs", "once", { "due_on" => "2026-12-04" }, due_on: "2026-12-04")
    sign_in

    get agenda_month_path

    page = response.parsed_body
    expect(cell(page, "2026-12-07")["aria-label"]).to eq("lundi 7 décembre, tout fait")
    expect(cell(page, "2026-12-08")["aria-label"]).to eq("mardi 8 décembre, en retard ou non fait, à ne pas rater")
    expect(chip(page, "2026-12-08", "Sortir la poubelle")).to include("bg-danger")
    expect(chip(page, "2026-12-04", "Purger les radiateurs")).to include("bg-danger") # still late
    expect(cell(page, "2026-12-02")["aria-label"]).to eq("mercredi 2 décembre, non fait")
    expect(chip(page, "2026-12-02", "Arroser")).to include("line-through")
    expect(chip(page, "2026-12-07", "Mesurer le pH")).to include("line-through") # done
    expect(cell(page, "2026-12-14")["aria-label"]).to eq("lundi 14 décembre, 1 chose prévue")
    expect(chip(page, "2026-12-14", "Mesurer le pH")).to include("sky")
    expect(chip(page, "2026-12-21", "Mesurer le pH")).to include("border-dashed") # probable
    expect(chip(page, "2026-12-22", "Sortir la poubelle")).to include("lilac") # certain
    expect(page.at_css("#late-badge").text.squish).to eq("1 en retard")
  end

  it "shows four dots on a phone and three chips on a computer, then how many more, and nothing for a postponement" do
    moved = task("Changer l'ampoule", "once", { "due_on" => "2026-12-05" }, due_on: "2026-12-11")
    moved.occurrences.create!(due_at: Date.new(2026, 12, 5).in_time_zone, status: :postponed,
                              completed_at: Time.zone.parse("2026-12-05 20:00"))
    subjects = [ nil, create(:plant, household:), create(:equipment, household:, kind: "pool"),
                 create(:equipment, household:, kind: "dishwasher") ]
    subjects.each_with_index do |subject, index|
      task("Tâche #{index}", "once", { "due_on" => "2026-12-20" }, due_on: "2026-12-20", subject:)
    end
    sign_in

    get agenda_month_path

    page = response.parsed_body
    expect(cell(page, "2026-12-05")["aria-label"]).to eq("samedi 5 décembre")
    expect(chips(page, "2026-12-05")).to eq([])
    expect(chips(page, "2026-12-20").map(&:first)).to eq([ "Tâche 0", "Tâche 1", "Tâche 2" ])
    expect(cell(page, "2026-12-20").css("span").last.text).to eq("+1")
    expect(dots(page, "2026-12-20")).to eq([ "lilac", "green", "sky", "sky" ])
  end

  it "shows over the month, on a phone, the day chosen only, never a day out of it" do
    task("Sortir la poubelle", "once", { "due_on" => "2026-12-20" }, due_on: "2026-12-20")
    sign_in

    get agenda_month_path
    expect(response.parsed_body.at_css("#selected-day")).to be_nil

    get agenda_month_path(month: "2026-12", day: "2026-12-20")
    section = response.parsed_body.at_css("#selected-day")
    expect(section.at_css("h2").text).to eq("Dimanche 20 décembre")
    expect(section.at_css("section[aria-labelledby=selected-day-planned]").text).to include("Sortir la poubelle")
    expect(section.at_css("#selected-day-add")["href"])
      .to eq(new_task_path(on: "2026-12-20", return_to: agenda_month_path(day: "2026-12-20", month: "2026-12")))

    [ "2026-02-01", "demain" ].each do |day|
      get agenda_month_path(month: "2027-03", day:)
      expect(response.parsed_body.at_css("#selected-day")).to be_nil
    end
  end

  it "shows a day over the month in the Android app too, whatever its screen, and only what is opened to a guest" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    task("Mesurer le pH", "once", { "due_on" => "2026-12-20" }, due_on: "2026-12-20", subject: pool)
    task("Sortir la poubelle", "once", { "due_on" => "2026-12-20" }, due_on: "2026-12-20")
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Equipment:#{pool.id}" ] })
    sign_in(guest.user)

    get agenda_month_path(month: "2026-12", day: "2026-12-20"),
        headers: { "User-Agent" => "Hotwire Native Android; Turbo Native Android" }

    section = response.parsed_body.at_css("#selected-day")
    expect(response.parsed_body.at_css("#day-sheet")["class"]).not_to include("md:hidden")
    expect(section.css("li").map { |row| row.text.squish }).to eq([ "Mesurer le pH Piscine · Une fois" ])
  end

  it "leads back to the current month from the next one, which shows some of its days" do
    sign_in

    get agenda_month_path(month: "2027-01")

    page = response.parsed_body
    expect(page.css("main a").map(&:text)).to include("Aujourd'hui")
    expect(page.at_css("#selected-day")).to be_nil
  end

  it "goes from month to month, and ignores a month it cannot read" do
    sign_in

    get agenda_month_path(month: "2027-01")

    page = response.parsed_body
    expect(page.at_css("#month-title").text).to eq("Janvier 2027")
    expect(page.at_css("a[aria-label='Mois précédent : décembre 2026']")["href"])
      .to eq(agenda_month_path(month: "2026-12"))

    get agenda_month_path(month: "2027-13")

    expect(response.parsed_body.at_css("#month-title").text).to eq("Décembre 2026")
  end

  it "shows a guest only the marks of what is opened to them" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    task("Mesurer le pH", "once", { "due_on" => "2026-12-14" }, due_on: "2026-12-14", subject: pool)
    task("Sortir la poubelle", "once", { "due_on" => "2026-12-15" }, due_on: "2026-12-15")
    task("Purger", "once", { "due_on" => "2026-12-01" }, due_on: "2026-12-01")
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Equipment:#{pool.id}" ] })
    sign_in(guest.user)

    get agenda_month_path

    page = response.parsed_body
    expect(cell(page, "2026-12-14")["aria-label"]).to eq("lundi 14 décembre, 1 chose prévue")
    expect(cell(page, "2026-12-15")["aria-label"]).to eq("mardi 15 décembre")
    expect(page.at_css("#late-badge")).to be_nil
  end
end
