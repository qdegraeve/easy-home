require "rails_helper"

RSpec.describe Tasks::Complete do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }
  let(:plant) { create(:plant, :watered, interval_days: 3, last_watered_at: Time.zone.parse("2026-11-10 08:00")) }
  let(:occurrence) { plant.watering_task.pending_occurrence }

  around { |example| travel_to(Time.zone.parse("2026-11-16 18:30")) { example.run } }

  it "marks the occurrence done and creates the next one from the completion (sliding, even late)" do
    result = described_class.new.call(occurrence:, user:)

    expect(result).to be_success
    expect(occurrence.reload).to have_attributes(
      status: "done",
      completed_by: user,
      completed_at: Time.zone.parse("2026-11-16 18:30")
    )
    expect(plant.reload.watering_task.pending_occurrence.due_at).to eq(Time.zone.parse("2026-11-19 00:00"))
  end

  it "does not water twice on a double tap" do
    stale_copy = TaskOccurrence.find(occurrence.id)
    described_class.new.call(occurrence:, user:)

    result = described_class.new.call(occurrence: stale_copy, user:)

    expect(result.failure.first).to eq(:not_pending)
    expect(plant.watering_task.occurrences.done.count).to eq(2)
    expect(plant.watering_task.occurrences.pending.count).to eq(1)
  end

  it "rejects a second watering on the same day, accepts it the next day" do
    described_class.new.call(occurrence:, user:)
    next_occurrence = plant.reload.watering_task.pending_occurrence

    expect(described_class.new.call(occurrence: next_occurrence, user:).failure.first).to eq(:already_done_today)
    expect(next_occurrence.reload).to be_pending

    travel 1.day
    expect(described_class.new.call(occurrence: next_occurrence, user:)).to be_success
  end

  it "creates no next occurrence for a one-off task" do
    task = Tasks::Add.new.call(subject: plant, params: { title: "Tailler", due_on: "2026-11-16" }).value!

    expect(described_class.new.call(occurrence: task.pending_occurrence, user:)).to be_success
    expect(task.reload.pending_occurrence).to be_nil
    expect(task.occurrences.done.count).to eq(1)
  end

  it "rejects a deactivated task without writing anything" do
    plant.watering_task.update!(active: false)

    result = described_class.new.call(occurrence:, user:)

    expect(result.failure.first).to eq(:inactive)
    expect(occurrence.reload).to be_pending
  end

  it "does the reopened task when tapped on a page shown before the miss" do
    stale_copy = TaskOccurrence.find(occurrence.id)
    Tasks::MarkMissed.new.call # due on the 13th, 1 day of tolerance: missed on the 16th
    reopened = plant.watering_task.occurrences.pending.sole

    result = described_class.new.call(occurrence: stale_copy, user:)

    expect(result.value!).to eq(reopened)
    expect(reopened.reload).to be_done
    expect(stale_copy.reload).to be_missed
  end

  it "says it is too late for a one-off task missed" do
    task = create(:task, household: plant.household, subject: plant, title: "Traitement", template_key: nil,
                         importance: :critical, recurrence_type: :once, recurrence_config: { "due_on" => "2026-11-14" })
    missed = task.occurrences.create!(due_at: Time.zone.parse("2026-11-14 00:00"))
    Tasks::MarkMissed.new.call

    expect(described_class.new.call(occurrence: missed, user:).failure.first).to eq(:missed)
  end

  it "notes a watering done on a past day and goes on from that day, late but not missed at once" do
    result = described_class.new.call(occurrence:, user:, done_on: Date.new(2026, 11, 12))

    expect(result.value!.completed_at).to eq(Time.zone.parse("2026-11-12 12:00"))
    expect(plant.reload.watering_task.pending_occurrence.due_at).to eq(Time.zone.parse("2026-11-15 00:00"))
  end

  it "refuses a day more than a year ago" do
    result = described_class.new.call(occurrence:, user:, done_on: Date.new(2025, 11, 15))

    expect(result.failure.first).to eq(:too_old)
  end

  it "refuses a day in the future, or on or before the last completion" do
    described_class.new.call(occurrence:, user:, done_on: Date.new(2026, 11, 14))
    next_occurrence = plant.reload.watering_task.pending_occurrence

    expect(described_class.new.call(occurrence: next_occurrence, user:, done_on: Date.new(2026, 11, 17))
      .failure.first).to eq(:future_day)
    expect(described_class.new.call(occurrence: next_occurrence, user:, done_on: Date.new(2026, 11, 14))
      .failure.first).to eq(:before_last_done)
    expect(next_occurrence.reload).to be_pending
  end
end
