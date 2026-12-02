require "rails_helper"

RSpec.describe TaskHistoryQuery do
  include ActiveSupport::Testing::TimeHelpers

  # Thursday December 10th 2026, in Indian/Reunion (UTC+4).
  around { |example| travel_to(Time.zone.parse("2026-12-10 10:00")) { example.run } }

  let(:household) { create(:household) }

  def task(title, type: "sliding", **attributes)
    create(:task, household:, title:, template_key: nil, recurrence_type: type,
                  recurrence_config: type == "on_demand" ? {} : { "interval" => 1, "unit" => "weeks" }, **attributes)
  end

  def passage(task, due_on, closed_at, status: :done)
    task.occurrences.create!(due_at: Date.parse(due_on).in_time_zone, status:, completed_at: Time.zone.parse(closed_at))
  end

  def rows
    described_class.new.call(household_ids: household.id)
  end

  def often_late(title)
    rows.find { |row| row.task.title == title }.often_late
  end

  it "judges a passage late in the household's zone: done at 23:00 on its day is on time, a day late in UTC" do
    ph = task("Mesurer le pH")
    %w[2026-11-02 2026-11-09 2026-11-16].each { |day| passage(ph, day, "#{day} 23:00") } # 19:00 UTC, its day
    %w[2026-11-23 2026-11-30].each { |day| passage(ph, day, "#{Date.parse(day) + 1} 18:00") }

    expect(often_late("Mesurer le pH")).to be(false)

    passage(ph, "2026-12-07", "2026-12-08 01:30") # the next day: the third late

    expect(often_late("Mesurer le pH")).to be(true)
  end

  it "only looks at the last 2 months, and counts a miss reopened then done late once" do
    sheets = task("Changer les draps")
    passage(sheets, "2026-10-09", "2026-10-12") # before October 10th: too old
    passage(sheets, "2026-10-20", "2026-10-22")
    passage(sheets, "2026-11-03", "2026-11-04 02:00", status: :missed) # reopened (Tasks::MarkMissed)...
    passage(sheets, "2026-11-03", "2026-11-05 18:00") # ...then done late: one due date late

    expect(often_late("Changer les draps")).to be(false)

    passage(sheets, "2026-11-24", "2026-11-26 18:00")

    expect(often_late("Changer les draps")).to be(true)
  end

  it "never says often late of a task done when needed" do
    salt = task("Remettre du sel", type: "on_demand")
    3.times { |week| passage(salt, "2026-11-#{10 + (week * 7)}", "2026-11-#{12 + (week * 7)} 18:00") }

    expect(often_late("Remettre du sel")).to be(false)
  end

  it "sorts the most recently done first, then the tasks never done by title, accents aside" do
    passage(task("Zinguer le portail"), "2026-12-01", "2026-12-01 18:00")
    passage(task("Arroser la haie"), "2026-12-09", "2026-12-09 18:00")
    task("Élaguer le manguier")
    task("Dératiser le garage")

    expect(rows.map { |row| row.task.title })
      .to eq([ "Arroser la haie", "Zinguer le portail", "Dératiser le garage", "Élaguer le manguier" ])
  end

  it "sums the waterings up in one item, by their last time, and leaves out the stopped tasks" do
    %w[Basilic Ficus].each_with_index do |name, index|
      create(:plant, :watered, household:, name:, last_watered_at: Time.zone.parse("2026-12-0#{5 + index} 18:00"))
    end
    passage(task("Mesurer le pH"), "2026-12-08", "2026-12-08 18:00")
    task("Ancienne tâche", active: false)

    items = rows
    expect(items.map(&:class)).to eq([ described_class::Row, described_class::Waterings ])
    expect(items.last.rows.map { |row| row.task.subject.name }).to eq(%w[Ficus Basilic])
    expect(items.last.last_done.completed_at).to eq(Time.zone.parse("2026-12-06 18:00"))
  end
end
