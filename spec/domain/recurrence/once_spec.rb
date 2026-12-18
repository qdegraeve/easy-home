require "rails_helper"

RSpec.describe Recurrence::Once do
  it "falls on the planned day while not done" do
    expect(described_class.new(due_on: Date.new(2026, 11, 30)).next_due_on(last_completed_on: nil))
      .to eq(Date.new(2026, 11, 30))
  end

  it "has no occurrence left once done, even early or late" do
    recurrence = described_class.new(due_on: Date.new(2026, 11, 30))

    expect(recurrence.next_due_on(last_completed_on: Date.new(2026, 11, 20))).to be_nil
    expect(recurrence.next_due_on(last_completed_on: Date.new(2026, 12, 5))).to be_nil
  end

  it "accepts a past date (task late from its creation)" do
    expect(described_class.new(due_on: Date.new(2020, 2, 29)).next_due_on(last_completed_on: nil))
      .to eq(Date.new(2020, 2, 29))
  end

  [ nil, "2026-11-30", Time.current ].each do |value|
    it "rejects due_on = #{value.inspect}" do
      expect { described_class.new(due_on: value) }.to raise_error(Recurrence::InvalidConfig)
    end
  end

  describe "#dates_between" do
    it "is first_on alone, when within the range" do
      rule = described_class.new(due_on: Date.new(2026, 12, 12))
      december = { from: Date.new(2026, 12, 1), to: Date.new(2026, 12, 31) }

      expect(rule.dates_between(**december, first_on: Date.new(2026, 12, 12))).to eq([ Date.new(2026, 12, 12) ])
      expect(rule.dates_between(**december, first_on: Date.new(2027, 1, 2))).to eq([])
    end
  end
end
