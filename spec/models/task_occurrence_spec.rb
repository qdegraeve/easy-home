require "rails_helper"

RSpec.describe TaskOccurrence, type: :model do
  include ActiveSupport::Testing::TimeHelpers

  def count_queries(&)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name].in?([ "SCHEMA", "TRANSACTION" ]) || payload[:cached] }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &)
    count
  end

  it "requires the completion time of a done occurrence" do
    expect(build(:task_occurrence, status: :done, completed_at: nil)).not_to be_valid
    expect(build(:task_occurrence, status: :pending, completed_at: nil)).to be_valid
  end

  describe ".done_on?" do
    it "counts the local day (Indian/Reunion), not the UTC day" do
      task = create(:task)
      # 2026-11-17 01:00 in Reunion = 2026-11-16 21:00 UTC
      create(:task_occurrence, :done, task:, completed_at: Time.zone.parse("2026-11-17 01:00"))

      expect(task.occurrences.done_on?(Date.new(2026, 11, 17))).to be(true)
      expect(task.occurrences.done_on?(Date.new(2026, 11, 16))).to be(false)
    end
  end

  describe "#completable?" do
    it "offers a task done on its day from the evening before only, any other task any day" do
      bins = build_stubbed(:task, importance: :critical, recurrence_type: :fixed,
                                  recurrence_config: { "anchor_on" => "2026-12-13", "interval" => 1, "unit" => "weeks" })
      watering = build_stubbed(:task)
      today = Date.new(2026, 12, 10)

      expect(build_stubbed(:task_occurrence, task: bins, due_at: Time.zone.parse("2026-12-11")).completable?(today))
        .to be(true)
      expect(build_stubbed(:task_occurrence, task: bins, due_at: Time.zone.parse("2026-12-13")).completable?(today))
        .to be(false)
      expect(build_stubbed(:task_occurrence, task: watering, due_at: Time.zone.parse("2026-12-13"))
        .completable?(today)).to be(true)
    end
  end

  describe "#done_on_days" do
    it "offers the days after the last completion and the last postponement, within a year, up to today" do
      task = create(:task)
      create(:task_occurrence, :done, task:, completed_at: Time.zone.parse("2026-12-05 18:00"))
      pending = create(:task_occurrence, task:, due_at: Time.zone.parse("2026-12-08"))
      today = Date.new(2026, 12, 10)

      expect(pending.done_on_days(today)).to eq(Date.new(2026, 12, 6)..today)

      create(:task_occurrence, task:, status: :postponed, completed_at: Time.zone.parse("2026-12-08 09:00"))
      expect(TaskOccurrence.find(pending.id).done_on_days(today)).to eq(Date.new(2026, 12, 9)..today)
      expect(create(:task_occurrence).done_on_days(today)).to eq(Date.new(2025, 12, 10)..today)
    end
  end

  describe ".preload_last_closed_at" do
    it "reads the last completion and postponement of every task of a list in one query" do
      first, second = create(:task), create(:task)
      create(:task_occurrence, :done, task: first, completed_at: Time.zone.parse("2026-12-05 18:00"))
      create(:task_occurrence, task: second, status: :postponed, completed_at: Time.zone.parse("2026-12-07 09:00"))
      occurrences = [ create(:task_occurrence, task: first), create(:task_occurrence, task: second) ]

      days = nil
      queries = count_queries do
        described_class.preload_last_closed_at(occurrences)
        days = occurrences.map { |occurrence| occurrence.done_on_days(Date.new(2026, 12, 10)).begin }
      end

      expect(queries).to eq(1)
      expect(days).to eq([ Date.new(2026, 12, 6), Date.new(2026, 12, 8) ])
    end
  end
end
