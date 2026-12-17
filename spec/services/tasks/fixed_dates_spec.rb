require "rails_helper"

# Fixed dates through the task services (docs/conception/equipements-et-taches.md, "Après un oubli"): the yellow bin
# every other Tuesday from Tuesday December 1st 2026 (must not be missed), and a yearly flexible task.
RSpec.describe "Fixed dates", type: :model do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }
  let(:user) { create(:household_member, household:).user }

  def add(title:, due_on:, interval:, unit:, critical: false, weekdays: [])
    params = { title:, recurrence_type: "fixed", due_on:, interval:, unit:, weekdays:, critical: critical ? "1" : "0" }
    Tasks::Add.new.call(household:, params:).value!
  end

  def bins
    add(title: "Sortir la poubelle jaune", due_on: "2026-12-01", interval: "2", unit: "weeks", critical: true)
  end

  def due_on(task)
    task.reload.pending_occurrence&.due_at&.to_date
  end

  # Time moves forward through the example (travel_to without a block: the around block already travels).
  def at(time)
    travel_to(Time.zone.parse(time))
    yield
  end

  def complete(task, at:)
    at(at) { Tasks::Complete.new.call(occurrence: task.reload.pending_occurrence, user:) }
  end

  def mark_missed(at:)
    at(at) { Tasks::MarkMissed.new.call }
  end

  around { |example| travel_to(Time.zone.parse("2026-11-20 10:00")) { example.run } }

  it "opens the anchor, then two weeks later whether done the evening before, on the day or late" do
    [ "2026-11-30 19:00", "2026-12-01 07:00", "2026-12-02 09:00" ].each do |done_at|
      task = bins
      expect(due_on(task)).to eq(Date.new(2026, 12, 1))

      complete(task, at: done_at)

      expect(due_on(task)).to eq(Date.new(2026, 12, 15)), done_at
      task.destroy!
    end
  end

  it "comes back to the rule after a postponement done the next day" do
    task = bins
    at("2026-12-01 08:00") { Tasks::Postpone.new.call(occurrence: task.pending_occurrence, user:) }
    expect(due_on(task)).to eq(Date.new(2026, 12, 2))

    complete(task, at: "2026-12-02 08:00")

    expect(due_on(task)).to eq(Date.new(2026, 12, 15))
  end

  it "misses a forgotten collection the next day and opens the next one, never catching it up" do
    task = bins

    mark_missed(at: "2026-12-02 01:00")

    expect(task.occurrences.missed.sole.due_at.to_date).to eq(Date.new(2026, 12, 1))
    expect(due_on(task)).to eq(Date.new(2026, 12, 15))
    expect(task.pending_occurrence).not_to be_reopened_after_miss
  end

  it "reopens a forgotten flexible yearly task once, then back on its day the next year" do
    task = add(title: "Préparer la saison cyclonique", due_on: "2026-11-01", interval: "1", unit: "years")
    expect(due_on(task)).to eq(Date.new(2027, 11, 1)) # a past anchor jumps to its next date

    task = add(title: "Vérifier la trousse", due_on: "2026-11-25", interval: "1", unit: "years")
    mark_missed(at: "2026-11-29 01:00") # 3 days of tolerance
    expect(task.occurrences.missed.count).to eq(1)
    expect(task.reload.pending_occurrence).to have_attributes(reopened_after_miss: true)
    expect(due_on(task)).to eq(Date.new(2026, 11, 25))

    mark_missed(at: "2026-12-10 01:00")
    expect(task.occurrences.missed.count).to eq(1) # never missed again

    complete(task, at: "2026-12-10 09:00")
    expect(due_on(task)).to eq(Date.new(2027, 11, 25))
  end

  it "comes back to the open date when a completion is cancelled" do
    task = bins
    done = complete(task, at: "2026-12-01 07:00").value!

    at("2026-12-01 08:00") { Tasks::CancelCompletion.new.call(occurrence: done) }

    expect(due_on(task)).to eq(Date.new(2026, 12, 1))
    expect(task.occurrences.done).to be_empty
  end

  it "replays the rule after a cancelled completion that followed a miss" do
    task = bins
    mark_missed(at: "2026-12-02 01:00")
    done = complete(task, at: "2026-12-15 07:00").value!
    expect(due_on(task)).to eq(Date.new(2026, 12, 29))

    at("2026-12-15 08:00") { Tasks::CancelCompletion.new.call(occurrence: done) }

    expect(due_on(task)).to eq(Date.new(2026, 12, 15))
  end

  it "moves the whole series when the next date is edited" do
    task = bins

    Tasks::Update.new.call(task:, params: { title: task.title, recurrence_type: "fixed", due_on: "2026-12-03",
                                            interval: "2", unit: "weeks" })
    complete(task, at: "2026-12-03 07:00")

    expect(due_on(task)).to eq(Date.new(2026, 12, 17))
  end

  it "refuses a stale tap after a miss moved the task to the next collection: the day it was done is asked" do
    task = bins
    missed = task.pending_occurrence

    result = at("2026-12-02 00:30") do
      Tasks::MarkMissed.new.call
      Tasks::Complete.new.call(occurrence: missed, user:)
    end

    expect(result.failure.first).to eq(:day_to_give)
    expect(missed.reload).to be_missed
    expect(due_on(task)).to eq(Date.new(2026, 12, 15))
  end

  it "misses a postponed collection forgotten the next day, then opens the next one" do
    task = bins
    at("2026-12-01 08:00") { Tasks::Postpone.new.call(occurrence: task.pending_occurrence, user:) }

    mark_missed(at: "2026-12-03 01:00")

    expect(task.occurrences.missed.sole.due_at.to_date).to eq(Date.new(2026, 12, 2))
    expect(due_on(task)).to eq(Date.new(2026, 12, 15))
  end

  it "brings back the postponed date when its completion is cancelled" do
    task = bins
    at("2026-12-01 08:00") { Tasks::Postpone.new.call(occurrence: task.pending_occurrence, user:) }
    done = complete(task, at: "2026-12-02 07:00").value!

    at("2026-12-02 08:00") { Tasks::CancelCompletion.new.call(occurrence: done) }

    expect(due_on(task)).to eq(Date.new(2026, 12, 2))
  end

  it "reopens again a flexible task whose late completion after a miss is cancelled" do
    task = add(title: "Vérifier la trousse", due_on: "2026-11-25", interval: "1", unit: "years")
    mark_missed(at: "2026-11-29 01:00")
    done = complete(task, at: "2026-12-10 09:00").value!

    at("2026-12-10 10:00") { Tasks::CancelCompletion.new.call(occurrence: done) }

    expect(task.reload.pending_occurrence).to have_attributes(reopened_after_miss: true)
    expect(due_on(task)).to eq(Date.new(2026, 11, 25))
  end

  it "brings back a date past its tolerance when a late completion is cancelled: it is then missed like any other" do
    task = add(title: "Rentrer la poubelle", due_on: "2026-12-01", interval: "2", unit: "weeks")
    done = complete(task, at: "2026-12-03 09:00").value!

    at("2026-12-05 09:00") { Tasks::CancelCompletion.new.call(occurrence: done) }
    expect(due_on(task)).to eq(Date.new(2026, 12, 1))

    mark_missed(at: "2026-12-05 10:00")
    expect(task.occurrences.missed.sole.due_at.to_date).to eq(Date.new(2026, 12, 1))
    expect(task.reload.pending_occurrence).to have_attributes(reopened_after_miss: true)
  end

  describe "done another day" do
    # The grey bin on Wednesday and Sunday, from Wednesday December 9th 2026, must not be missed.
    def grey_bin
      add(title: "Sortir la poubelle grise", due_on: "2026-12-09", interval: "1", unit: "weeks", critical: true,
          weekdays: %w[3 7])
    end

    def complete_on(occurrence, done_on, at:)
      at(at) { Tasks::Complete.new.call(occurrence: occurrence.reload, user:, done_on: Date.iso8601(done_on)) }
    end

    it "never does the next collection days before it, but catches up the missed one, keeping the next date" do
      task = grey_bin
      missed = task.pending_occurrence
      mark_missed(at: "2026-12-10 01:05")
      sunday = task.reload.pending_occurrence

      refused = at("2026-12-10 07:30") { Tasks::Complete.new.call(occurrence: sunday, user:) }
      expect(refused.failure.first).to eq(:not_yet_due)

      expect(complete_on(missed, "2026-12-10", at: "2026-12-10 07:30")).to be_success
      expect(missed.reload).to have_attributes(status: "done", completed_by: user,
                                               completed_at: Time.zone.parse("2026-12-10 07:30"))
      expect(due_on(task)).to eq(Date.new(2026, 12, 13))
    end

    it "catches up a miss on a past day, from the evening before it to the day before the next one" do
      task = grey_bin
      missed = task.pending_occurrence
      mark_missed(at: "2026-12-10 01:05")

      expect(complete_on(missed, "2026-12-07", at: "2026-12-13 09:00").failure.first).to eq(:not_yet_due)
      expect(complete_on(missed, "2026-12-13", at: "2026-12-13 09:00").failure.first).to eq(:after_next)
      expect(complete_on(missed, "2026-12-14", at: "2026-12-13 09:00").failure.first).to eq(:future_day)
      expect(complete_on(missed, "2026-12-09", at: "2026-12-13 09:00")).to be_success

      expect(missed.reload.completed_at).to eq(Time.zone.parse("2026-12-09 12:00"))
      expect(due_on(task)).to eq(Date.new(2026, 12, 13))
    end

    it "refuses a day on or before a postponement, but not today, done after it" do
      task = grey_bin
      at("2026-12-09 08:00") { Tasks::Postpone.new.call(occurrence: task.pending_occurrence, user:) }

      postponed = complete_on(task.reload.pending_occurrence, "2026-12-09", at: "2026-12-10 09:00")
      expect(postponed.failure.first).to eq(:before_last_postponed)

      travel_to(Time.zone.parse("2026-12-09 19:00"))
      expect(Tasks::Complete.new.call(occurrence: task.reload.pending_occurrence, user:)).to be_success
    end

    it "no longer catches up a miss once the next collection is closed too" do
      task = grey_bin
      missed = task.pending_occurrence
      mark_missed(at: "2026-12-10 01:05")
      mark_missed(at: "2026-12-14 01:05")

      expect(complete_on(missed, "2026-12-10", at: "2026-12-14 09:00").failure.first).to eq(:missed)
    end

    it "turns the miss of a reopened flexible task done before it was noted into its completion" do
      task = add(title: "Vérifier la trousse", due_on: "2026-11-25", interval: "1", unit: "years")
      mark_missed(at: "2026-11-29 01:00") # 3 days of tolerance

      result = complete_on(task.reload.pending_occurrence, "2026-11-27", at: "2026-12-10 09:00")

      expect(result.value!).to have_attributes(status: "done", due_at: Time.zone.parse("2026-11-25 00:00"),
                                               completed_at: Time.zone.parse("2026-11-27 12:00"))
      expect(task.occurrences.group(:status).count).to eq("done" => 1, "pending" => 1)
      expect(due_on(task)).to eq(Date.new(2027, 11, 25))
    end

    it "keeps the miss of a reopened task done after it was noted" do
      task = add(title: "Vérifier la trousse", due_on: "2026-11-25", interval: "1", unit: "years")
      mark_missed(at: "2026-11-29 01:00")

      complete_on(task.reload.pending_occurrence, "2026-11-29", at: "2026-12-10 09:00")

      expect(task.occurrences.group(:status).count).to eq("missed" => 1, "done" => 1, "pending" => 1)
    end
  end

  describe "on some days of the week" do
    # The pool on Monday, Wednesday and Saturday, from Monday November 30th 2026 (check boxes: a blank hidden value).
    def pool(critical: false)
      add(title: "Nettoyer la piscine", due_on: "2026-11-30", interval: "1", unit: "weeks", critical:,
          weekdays: [ "", "1", "3", "6" ])
    end

    it "keeps the chosen days and goes through them, done on the day or late" do
      task = pool
      expect(task.recurrence_config["weekdays"]).to eq([ 1, 3, 6 ])
      expect(due_on(task)).to eq(Date.new(2026, 11, 30))

      complete(task, at: "2026-11-30 17:00")
      expect(due_on(task)).to eq(Date.new(2026, 12, 2))

      complete(task, at: "2026-12-03 08:00") # a day late
      expect(due_on(task)).to eq(Date.new(2026, 12, 5))
    end

    it "opens on the first chosen day after a date outside them" do
      task = add(title: "Nettoyer la piscine", due_on: "2026-12-01", interval: "1", unit: "weeks",
                 weekdays: %w[1 3 6])

      expect(due_on(task)).to eq(Date.new(2026, 12, 2))
    end

    it "misses a forgotten date that must not be missed and opens the next chosen day" do
      task = pool(critical: true)

      mark_missed(at: "2026-12-01 01:00")

      expect(task.occurrences.missed.sole.due_at.to_date).to eq(Date.new(2026, 11, 30))
      expect(due_on(task)).to eq(Date.new(2026, 12, 2))
    end

    it "reopens a forgotten flexible date once, then goes on from its completion" do
      task = pool

      mark_missed(at: "2026-12-02 01:00") # 1 day of tolerance
      expect(task.reload.pending_occurrence).to have_attributes(reopened_after_miss: true)
      expect(due_on(task)).to eq(Date.new(2026, 11, 30))

      complete(task, at: "2026-12-02 09:00")
      expect(due_on(task)).to eq(Date.new(2026, 12, 5))
    end

    it "keeps the chosen days when the task is renamed" do
      task = pool
      form = TaskForm.from(task.reload)

      Tasks::Update.new.call(task:, params: form.attributes.merge("title" => "Piscine"))

      expect(task.reload.recurrence.weekdays).to eq([ 1, 3, 6 ])
    end
  end

  describe "every month on a day" do
    it "keeps the 31st of a past date that opens on the 30th" do
      task = add(title: "Relever le compteur", due_on: "2026-10-31", interval: "1", unit: "months")
      expect(due_on(task)).to eq(Date.new(2026, 11, 30))

      complete(task, at: "2026-11-30 09:00")
      expect(due_on(task)).to eq(Date.new(2026, 12, 31))
      expect(task.recurrence.day).to eq(31)

      Tasks::Update.new.call(task:, params: TaskForm.from(task.reload).attributes.merge("title" => "Compteur"))
      expect(task.reload.recurrence.day).to eq(31)
    end

    it "comes back on the same day of the month, the 31st on the last day of a shorter month" do
      task = add(title: "Relever le compteur", due_on: "2026-12-31", interval: "1", unit: "months")

      complete(task, at: "2026-12-31 09:00")
      expect(due_on(task)).to eq(Date.new(2027, 1, 31))

      complete(task, at: "2027-01-31 09:00")
      expect(due_on(task)).to eq(Date.new(2027, 2, 28))

      complete(task, at: "2027-02-28 09:00")
      expect(due_on(task)).to eq(Date.new(2027, 3, 31))
    end
  end

  describe "editing without changing the date" do
    def rename(task, title)
      form = TaskForm.from(task.reload)
      Tasks::Update.new.call(task:, params: form.attributes.merge("title" => title))
    end

    def change(task, **params)
      Tasks::Update.new.call(task:, params: TaskForm.from(task.reload).attributes.merge(params.stringify_keys))
    end

    it "starts a new step from the open date: every other week turned into every month on the 15th" do
      task = bins
      complete(task, at: "2026-12-01 07:00")
      expect(due_on(task)).to eq(Date.new(2026, 12, 15))

      change(task, interval: "1", unit: "months")

      expect(task.reload.recurrence).to have_attributes(anchor_on: Date.new(2026, 12, 15), unit: "months", day: 15)
      complete(task, at: "2026-12-15 07:00")
      expect(due_on(task)).to eq(Date.new(2027, 1, 15))
    end

    it "moves the open date to a chosen day when the days change" do
      task = bins

      change(task, weekdays: %w[3 6]) # Wednesday and Saturday, every other week

      expect(due_on(task)).to eq(Date.new(2026, 12, 2))
    end

    it "keeps the weekday of a postponed collection" do
      task = bins
      at("2026-12-01 08:00") { Tasks::Postpone.new.call(occurrence: task.pending_occurrence, user:) }

      rename(task, "Sortir le bac jaune")
      complete(task, at: "2026-12-02 07:00")

      expect(task.reload.recurrence.anchor_on).to eq(Date.new(2026, 12, 1))
      expect(due_on(task)).to eq(Date.new(2026, 12, 15))
    end

    it "keeps a flexible task reopened after a miss on its date" do
      task = add(title: "Vérifier la trousse", due_on: "2026-11-25", interval: "1", unit: "years")
      mark_missed(at: "2026-11-29 01:00")

      rename(task, "Vérifier la trousse de secours")

      expect(due_on(task)).to eq(Date.new(2026, 11, 25))
      expect(task.pending_occurrence).to be_reopened_after_miss
    end
  end
end
