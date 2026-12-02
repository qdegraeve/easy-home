require "rails_helper"

RSpec.describe CalendarQuery do
  include ActiveSupport::Testing::TimeHelpers

  # Wednesday November 18th 2026.
  around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

  let(:household) { create(:household) }
  let(:user) { create(:user) }

  def task(title, type, config, due_on: nil, **attributes)
    created = create(:task, household:, title:, template_key: nil, recurrence_type: type,
                            recurrence_config: config, **attributes)
    created.occurrences.create!(due_at: Date.parse(due_on).in_time_zone) if due_on
    created
  end

  def calendar(from, to, query: described_class.new)
    query.call(household_ids: household.id, from: Date.parse(from), to: Date.parse(to))
  end

  def days(result, title)
    result.flat_map do |date, entries|
      entries.select { |entry| entry.task.title == title }.map { |entry| [ date.iso8601, entry.kind ] }
    end
  end

  it "puts a done occurrence on the day it was done, missed and postponed ones on the day they were due" do
    filter = task("Nettoyer le filtre", "sliding", { "interval" => 1, "unit" => "months" })
    filter.occurrences.create!(due_at: Date.new(2026, 11, 2).in_time_zone, status: :done, completed_by: user,
                               completed_at: Time.zone.parse("2026-11-04 19:00"))
    bins = task("Sortir la poubelle", "fixed", { "anchor_on" => "2026-11-03", "interval" => 2, "unit" => "weeks" },
                importance: :critical)
    bins.occurrences.create!(due_at: Date.new(2026, 11, 3).in_time_zone, status: :missed,
                             completed_at: Time.zone.parse("2026-11-04 02:00"))
    sheets = task("Changer les draps", "once", { "due_on" => "2026-11-10" })
    sheets.occurrences.create!(due_at: Date.new(2026, 11, 10).in_time_zone, status: :postponed,
                               completed_at: Time.zone.parse("2026-11-10 20:00"))

    result = calendar("2026-11-01", "2026-11-17")

    expect(days(result, "Nettoyer le filtre")).to eq([ [ "2026-11-04", :done ] ])
    expect(result[Date.new(2026, 11, 4)].first.occurrence.completed_by).to eq(user)
    expect(days(result, "Sortir la poubelle")).to eq([ [ "2026-11-03", :missed ] ])
    expect(days(result, "Changer les draps")).to eq([ [ "2026-11-10", :postponed ] ])
  end

  it "keeps a done occurrence of the rain, without anybody" do
    plant = create(:plant, household:)
    watering = create(:task, household:, subject: plant)
    watering.occurrences.create!(due_at: Date.new(2026, 11, 17).in_time_zone, status: :done, source: :rain,
                                 completed_at: Time.zone.parse("2026-11-17 18:00"))

    entry = calendar("2026-11-17", "2026-11-17").fetch(Date.new(2026, 11, 17)).sole

    expect([ entry.kind, entry.occurrence.completed_by ]).to eq([ :done, nil ])
  end

  it "projects the dates of a fixed rule as planned, up to 3 months ahead" do
    task("Sortir la poubelle", "fixed", { "anchor_on" => "2026-11-24", "interval" => 2, "unit" => "weeks" },
         due_on: "2026-11-24")

    result = calendar("2026-11-01", "2027-03-31")

    expect(days(result, "Sortir la poubelle")).to eq([
      [ "2026-11-24", :due ], [ "2026-12-08", :planned ], [ "2026-12-22", :planned ], [ "2027-01-05", :planned ],
      [ "2027-01-19", :planned ], [ "2027-02-02", :planned ], [ "2027-02-16", :planned ]
    ])
  end

  it "projects a task after the last time as probable, from today when it is late" do
    task("Mesurer le pH", "sliding", { "interval" => 1, "unit" => "weeks" }, due_on: "2026-11-16")

    result = calendar("2026-11-01", "2026-12-10")

    expect(days(result, "Mesurer le pH")).to eq([
      [ "2026-11-16", :due ], [ "2026-11-25", :probable ], [ "2026-12-02", :probable ], [ "2026-12-09", :probable ]
    ])
  end

  it "shows only the days of the range, projections included" do
    task("Arroser", "sliding", { "interval" => 3, "unit" => "days" }, due_on: "2026-11-19")

    result = calendar("2026-12-01", "2026-12-07")

    # November 19th, 22nd, 25th, 28th, then:
    expect(days(result, "Arroser"))
      .to eq([ [ "2026-12-01", :probable ], [ "2026-12-04", :probable ], [ "2026-12-07", :probable ] ])
  end

  it "projects nothing for a one-off task, a task done when needed, or a stopped one" do
    task("Changer l'ampoule", "once", { "due_on" => "2026-11-20" }, due_on: "2026-11-20")
    task("Remettre du sel", "on_demand", {})
    task("Vider la gouttière", "sliding", { "interval" => 1, "unit" => "weeks" }, due_on: "2026-11-20", active: false)

    result = calendar("2026-11-01", "2027-02-28")

    expect(result.values.flatten.map { |entry| [ entry.task.title, entry.kind ] })
      .to eq([ [ "Changer l'ampoule", :due ] ])
  end

  it "keeps to the households asked, and to what is opened to a guest through the policy scopes" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    ph = task("Mesurer le pH", "sliding", { "interval" => 1, "unit" => "weeks" }, due_on: "2026-11-20", subject: pool)
    ph.occurrences.create!(due_at: Date.new(2026, 11, 13).in_time_zone, status: :done, completed_by: user,
                           completed_at: Time.zone.parse("2026-11-13 09:00"))
    bins = task("Sortir la poubelle", "once", { "due_on" => "2026-11-20" }, due_on: "2026-11-20")
    bins.occurrences.create!(due_at: Date.new(2026, 11, 6).in_time_zone, status: :done, completed_by: user,
                             completed_at: Time.zone.parse("2026-11-06 09:00"))
    other = create(:task, household: create(:household), title: "Ailleurs", template_key: nil, recurrence_type: "once",
                          recurrence_config: { "due_on" => "2026-11-20" })
    other.occurrences.create!(due_at: Date.new(2026, 11, 20).in_time_zone)
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Equipment:#{pool.id}" ] })
    query = described_class.new(tasks: TaskPolicy::Scope.new(guest.user, Task).resolve,
                                occurrences: TaskOccurrencePolicy::Scope.new(guest.user, TaskOccurrence).resolve)

    result = calendar("2026-11-01", "2026-11-30", query:)

    expect(result.values.flatten.map { |entry| [ entry.task.title, entry.kind ] }.uniq)
      .to eq([ [ "Mesurer le pH", :done ], [ "Mesurer le pH", :due ], [ "Mesurer le pH", :probable ] ])
  end

  it "sorts a day: a task that must not be missed first, then by title, whatever the accents and case" do
    [ "arroser", "Sortir la poubelle", "Étendre le linge", "Balayer" ].each do |title|
      task(title, "once", { "due_on" => "2026-11-20" }, due_on: "2026-11-20",
                          importance: title.start_with?("Sortir") ? :critical : :flexible)
    end

    result = calendar("2026-11-20", "2026-11-20")

    expect(result.fetch(Date.new(2026, 11, 20)).map { |entry| entry.task.title })
      .to eq([ "Sortir la poubelle", "arroser", "Balayer", "Étendre le linge" ])
  end

  it "says once a watering missed then reopened: late on its day, not also missed" do
    plant = create(:plant, household:)
    watering = create(:task, household:, subject: plant, title: "Arrosage")
    watering.occurrences.create!(due_at: Date.new(2026, 11, 14).in_time_zone, status: :missed,
                                 completed_at: Time.zone.parse("2026-11-16 02:00"))
    watering.occurrences.create!(due_at: Date.new(2026, 11, 14).in_time_zone, reopened_after_miss: true)

    result = calendar("2026-11-14", "2026-11-17")

    expect(days(result, "Arrosage")).to eq([ [ "2026-11-14", :due ] ])
  end

  it "projects a late task on fixed dates as probable, from today" do
    task("Purger les radiateurs", "fixed", { "anchor_on" => "2026-11-11", "interval" => 1, "unit" => "weeks" },
         due_on: "2026-11-11")

    result = calendar("2026-11-01", "2026-11-30")

    expect(days(result, "Purger les radiateurs"))
      .to eq([ [ "2026-11-11", :due ], [ "2026-11-25", :probable ] ])
  end

  it "shows a task done today, then its next date opened by the completion, then the projection" do
    pool = task("Mesurer le pH", "sliding", { "interval" => 1, "unit" => "weeks" }, due_on: "2026-11-18")
    Tasks::Complete.new.call(occurrence: pool.pending_occurrence, user:)

    result = calendar("2026-11-18", "2026-12-02")

    expect(days(result, "Mesurer le pH"))
      .to eq([ [ "2026-11-18", :done ], [ "2026-11-25", :due ], [ "2026-12-02", :probable ] ])
  end

  it "comes back to the rule after a postponement of fixed dates" do
    bins = task("Sortir la poubelle", "fixed", { "anchor_on" => "2026-11-17", "interval" => 1, "unit" => "weeks" },
                due_on: "2026-11-18")
    bins.occurrences.create!(due_at: Date.new(2026, 11, 17).in_time_zone, status: :postponed,
                             completed_at: Time.zone.parse("2026-11-17 20:00"))

    result = calendar("2026-11-16", "2026-11-30")

    expect(days(result, "Sortir la poubelle")).to eq([
      [ "2026-11-17", :postponed ], [ "2026-11-18", :due ], [ "2026-11-24", :planned ]
    ])
  end

  it "projects up to 3 months from today exactly, nothing in a month beyond, the past of a month only" do
    task("Arroser", "sliding", { "interval" => 1, "unit" => "days" }, due_on: "2026-11-18")

    expect(calendar("2027-02-01", "2027-02-28").keys.last).to eq(Date.new(2027, 2, 18))
    expect(calendar("2027-03-01", "2027-03-31")).to eq({})
    expect(calendar("2026-10-01", "2026-10-31")).to eq({})
  end
end
