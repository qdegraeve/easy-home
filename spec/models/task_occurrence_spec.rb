require "rails_helper"

RSpec.describe TaskOccurrence, type: :model do
  include ActiveSupport::Testing::TimeHelpers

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
end
