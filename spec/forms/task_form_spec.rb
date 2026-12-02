require "rails_helper"

RSpec.describe TaskForm do
  include ActiveSupport::Testing::TimeHelpers

  def form(recurrence_type, interval, unit)
    described_class.new(title: "Tâche", due_on: Date.new(2026, 12, 1), recurrence_type:, interval:, unit:)
  end

  it "accepts every N days, weeks, months or years after the last time within their bounds" do
    { "days" => 60, "weeks" => 52, "months" => 24, "years" => 10 }.each do |unit, max|
      expect(form("sliding", max, unit)).to be_valid, unit
      expect(form("sliding", max + 1, unit)).not_to be_valid, unit
      expect(form("sliding", 0, unit)).not_to be_valid, unit
    end
    expect(form("sliding", 3, "hours")).not_to be_valid
    expect(form("sliding", 3, nil)).not_to be_valid
  end

  it "accepts fixed dates in weeks, months or years only, with their own message" do
    expect(form("fixed", 2, "weeks")).to be_valid
    expect(form("fixed", 3, "months")).to be_valid
    expect(form("fixed", 1, "years")).to be_valid

    days = form("fixed", 3, "days")
    expect(days).not_to be_valid
    expect(days.errors[:interval].join).to include("pour un jour fixe")
    expect(form("fixed", 13, "months")).not_to be_valid
  end

  it "keeps the checked days of fixed dates in weeks only, as ISO numbers, and refuses other days" do
    weekly = TaskForm.new(title: "Piscine", recurrence_type: "fixed", due_on: Date.new(2026, 11, 30), interval: 1,
                          unit: "weeks", weekdays: [ "", "6", "1", "3", "1" ])
    expect(weekly.task_attributes[:recurrence_config]["weekdays"]).to eq([ 1, 3, 6 ])

    weekly.weekdays = [ "" ]
    expect(weekly.task_attributes[:recurrence_config]).not_to have_key("weekdays")

    weekly.weekdays = [ "1" ]
    weekly.unit = "months"
    expect(weekly.task_attributes[:recurrence_config]).not_to have_key("weekdays")

    weekly.unit = "weeks"
    weekly.weekdays = [ "8" ]
    expect(weekly).not_to be_valid
    weekly.weekdays = [ "lundi" ]
    expect(weekly).not_to be_valid
  end

  describe "#upcoming_dates" do
    # Monday November 16th 2026.
    let(:today) { Date.new(2026, 11, 16) }

    def upcoming(today: self.today, **attributes)
      TaskForm.new(title: "", due_on: Date.new(2026, 11, 18), interval: 1, unit: "weeks", **attributes)
        .upcoming_dates(today:)
    end

    it "gives the date of a one-off task" do
      expect(upcoming(recurrence_type: "once")).to eq([ Date.new(2026, 11, 18) ])
    end

    it "gives three dates after the last time, each one done on its day" do
      expect(upcoming(recurrence_type: "sliding", interval: 3, unit: "days"))
        .to eq([ Date.new(2026, 11, 18), Date.new(2026, 11, 21), Date.new(2026, 11, 24) ])
      expect(upcoming(recurrence_type: "sliding", unit: "months", due_on: Date.new(2027, 1, 31)))
        .to eq([ Date.new(2027, 1, 31), Date.new(2027, 2, 28), Date.new(2027, 3, 28) ])
    end

    it "gives the first three dates of fixed dates from today, on the checked days" do
      expect(upcoming(recurrence_type: "fixed", weekdays: %w[1 3 6]))
        .to eq([ Date.new(2026, 11, 18), Date.new(2026, 11, 21), Date.new(2026, 11, 23) ])
      expect(upcoming(recurrence_type: "fixed", interval: 2, due_on: Date.new(2026, 11, 2)))
        .to eq([ Date.new(2026, 11, 16), Date.new(2026, 11, 30), Date.new(2026, 12, 14) ])
      expect(upcoming(recurrence_type: "fixed", unit: "months", due_on: Date.new(2026, 10, 31)))
        .to eq([ Date.new(2026, 11, 30), Date.new(2026, 12, 31), Date.new(2027, 1, 31) ])
    end

    it "starts from the first date as saved: never past the tolerance, sooner for a task that must not be missed" do
      # Every Tuesday, given Tuesday 17th on Friday 20th: past the 2 days of tolerance, the next Tuesday.
      expect(upcoming(recurrence_type: "fixed", due_on: Date.new(2026, 11, 17), today: Date.new(2026, 11, 20)).first)
        .to eq(Date.new(2026, 11, 24))
      # Given Tuesday 17th: within its tolerance, still that day, unless it must not be missed.
      expect(upcoming(recurrence_type: "fixed", due_on: Date.new(2026, 11, 17), today: Date.new(2026, 11, 18)).first)
        .to eq(Date.new(2026, 11, 17))
      expect(upcoming(recurrence_type: "fixed", due_on: Date.new(2026, 11, 17), critical: true,
                      today: Date.new(2026, 11, 18)).first).to eq(Date.new(2026, 11, 24))
      # Every 2 weeks after the last time, given November 1st on the 16th: 3 days of tolerance.
      expect(upcoming(recurrence_type: "sliding", interval: 2, due_on: Date.new(2026, 11, 1)))
        .to eq([ Date.new(2026, 11, 13), Date.new(2026, 11, 27), Date.new(2026, 12, 11) ])
    end

    it "matches the date the task gets when saved" do
      household = create(:household)
      [ { recurrence_type: "fixed", due_on: Date.new(2026, 11, 10), interval: 1, unit: "weeks" },
        { recurrence_type: "fixed", due_on: Date.new(2026, 10, 31), interval: 1, unit: "months", critical: true },
        { recurrence_type: "sliding", due_on: Date.new(2026, 11, 1), interval: 2, unit: "weeks" },
        { recurrence_type: "once", due_on: Date.new(2026, 11, 2) } ].each do |rhythm|
        travel_to(Time.zone.parse("2026-11-18 10:00")) do
          form = TaskForm.new(title: "Tâche", **rhythm)
          task = Tasks::Add.new.call(household:, params: form.attributes).value!

          expect(task.pending_occurrence.due_at.to_date).to eq(form.upcoming_dates.first), rhythm.to_s
        end
      end
    end

    it "starts from the open date kept when editing a task, with the rule the task keeps" do
      household = create(:household)
      task = travel_to(Time.zone.parse("2026-11-18 10:00")) do
        params = { title: "Compteur", recurrence_type: "fixed", due_on: "2026-10-31", interval: "1", unit: "months" }
        Tasks::Add.new.call(household:, params:).value!
      end
      form = TaskForm.from(task)
      expect(form.due_on).to eq(Date.new(2026, 11, 30))

      expect(form.preview_rule(task:).day).to eq(31)
      expect(form.upcoming_dates(today: Date.new(2026, 11, 18), task:))
        .to eq([ Date.new(2026, 11, 30), Date.new(2026, 12, 31), Date.new(2027, 1, 31) ])

      form.unit = "weeks"
      expect(form.upcoming_dates(today: Date.new(2026, 11, 18), task:).first).to eq(Date.new(2026, 11, 30))
      expect(form.preview_rule(task:).unit).to eq("weeks")
    end

    it "gives nothing while the rhythm is incomplete or invalid, nor for a task done when needed" do
      expect(upcoming(recurrence_type: "on_demand")).to eq([])
      expect(upcoming(recurrence_type: "once", due_on: nil)).to eq([])
      expect(upcoming(recurrence_type: "sliding", interval: 0)).to eq([])
      expect(upcoming(recurrence_type: "fixed", unit: "days")).to eq([])
      expect(upcoming(recurrence_type: "fixed", weekdays: %w[9])).to eq([])
      expect(upcoming(recurrence_type: "nope")).to eq([])
    end
  end

  it "ignores the interval of a one-off task" do
    expect(form("once", nil, nil)).to be_valid
  end

  it "needs no date for a task done when needed, and keeps neither reminder nor importance for it" do
    form = described_class.new(title: "Sel", recurrence_type: "on_demand", reminder_time: "19:00", critical: true)

    expect(form).to be_valid
    expect(form.task_attributes).to include(recurrence_config: {}, reminder_minute: nil, importance: "flexible")
  end

  it "reads back each rhythm of a task" do
    household = create(:household)
    { "once" => {}, "sliding" => { interval: "3", unit: "months" }, "fixed" => { interval: "2", unit: "weeks" },
      "on_demand" => {} }.each do |rhythm, extra|
      params = { title: rhythm, recurrence_type: rhythm, due_on: ("2026-12-01" unless rhythm == "on_demand"), **extra }
      task = Tasks::Add.new.call(household:, params:).value!

      form = described_class.from(task)

      expect(form).to be_valid, rhythm
      expect(form.recurrence_type).to eq(rhythm)
    end
  end
end
