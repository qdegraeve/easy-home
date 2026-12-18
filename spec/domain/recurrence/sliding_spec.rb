require "rails_helper"

RSpec.describe Recurrence::Sliding do
  let(:zone) { ActiveSupport::TimeZone["Indian/Reunion"] }

  def next_due(interval, last_completed_on)
    described_class.new(interval:).next_due_on(last_completed_on: Date.parse(last_completed_on))
  end

  describe "#next_due_on" do
    it "falls interval_days days after the day of the completion" do
      expect(next_due(3, "2026-11-16")).to eq(Date.new(2026, 11, 19))
    end

    it "crosses the end of a month and of a year" do
      expect(next_due(3, "2026-11-29")).to eq(Date.new(2026, 12, 2))
      expect(next_due(5, "2026-12-30")).to eq(Date.new(2027, 1, 4))
    end

    it "counts February 29 in a leap year, not in a common year" do
      expect(next_due(1, "2028-02-28")).to eq(Date.new(2028, 2, 29))
      expect(next_due(1, "2027-02-28")).to eq(Date.new(2027, 3, 1))
    end

    it "accepts the 1 and 60 day bounds" do
      expect(next_due(1, "2026-11-16")).to eq(Date.new(2026, 11, 17))
      expect(next_due(60, "2026-11-16")).to eq(Date.new(2027, 1, 15))
    end
  end

  describe "never done" do
    include ActiveSupport::Testing::TimeHelpers

    around { |example| travel_to(zone.parse("2026-11-16 22:30")) { example.run } }

    it "starts from the start date when set, even in the past" do
      later = described_class.new(interval: 14, start_on: Date.new(2026, 11, 20))
      past = described_class.new(interval: 14, start_on: Date.new(2026, 11, 1))

      expect(later.next_due_on(last_completed_on: nil)).to eq(Date.new(2026, 11, 20))
      expect(past.next_due_on(last_completed_on: nil)).to eq(Date.new(2026, 11, 1))
    end

    it "falls interval_days days from today (the day of the current time zone) without a start date" do
      expect(described_class.new(interval: 3).next_due_on(last_completed_on: nil)).to eq(Date.new(2026, 11, 19))
    end

    it "ignores the start date once done" do
      recurrence = described_class.new(interval: 2, start_on: Date.new(2026, 12, 25))

      expect(recurrence.next_due_on(last_completed_on: Date.new(2026, 11, 16))).to eq(Date.new(2026, 11, 18))
    end

    it "rejects a start date that is not a date" do
      expect { described_class.new(interval: 2, start_on: "2026-11-20") }.to raise_error(Recurrence::InvalidConfig)
    end
  end

  describe "invalid interval" do
    [ 0, 61, -1, nil, "3", 2.5 ].each do |value|
      it "rejects #{value.inspect}" do
        expect { described_class.new(interval: value) }.to raise_error(Recurrence::InvalidConfig)
      end
    end
  end

  describe "weeks, months and years" do
    def next_on(interval, unit, done_on)
      described_class.new(interval:, unit:).next_due_on(last_completed_on: done_on)
    end

    it "counts N weeks, months or years after the last time" do
      expect(next_on(2, "weeks", Date.new(2026, 11, 16))).to eq(Date.new(2026, 11, 30))
      expect(next_on(3, "months", Date.new(2026, 11, 16))).to eq(Date.new(2027, 2, 16))
      expect(next_on(2, "years", Date.new(2026, 11, 16))).to eq(Date.new(2028, 11, 16))
    end

    it "falls on the last day of a shorter month, and on February 28th after a 29th" do
      expect(next_on(1, "months", Date.new(2027, 1, 31))).to eq(Date.new(2027, 2, 28))
      expect(next_on(1, "years", Date.new(2028, 2, 29))).to eq(Date.new(2029, 2, 28))
    end

    it "has a period for the tolerance, and an interval in days only for a rule in days" do
      expect(described_class.new(interval: 3, unit: "months").period_days).to eq(90)
      expect(described_class.new(interval: 2, unit: "weeks").period_days).to eq(14)
      expect(described_class.new(interval: 3, unit: "months").interval_days).to be_nil
      expect(described_class.new(interval: 3).interval_days).to eq(3)
    end

    it "refuses an interval out of the bounds of its unit" do
      expect { described_class.new(interval: 61, unit: "days") }.to raise_error(Recurrence::InvalidConfig)
      expect { described_class.new(interval: 25, unit: "months") }.to raise_error(Recurrence::InvalidConfig)
      expect { described_class.new(interval: 11, unit: "years") }.to raise_error(Recurrence::InvalidConfig)
      expect { described_class.new(interval: 1, unit: "hours") }.to raise_error(Recurrence::InvalidConfig)
    end
  end

  describe "#dates_between" do
    def dates(rule, from, to, first_on)
      rule.dates_between(from: Date.parse(from), to: Date.parse(to), first_on: Date.parse(first_on)).map(&:iso8601)
    end

    it "gives first_on then one period after the other, within the range" do
      rule = described_class.new(interval: 3)

      expect(dates(rule, "2026-12-01", "2026-12-12", "2026-12-01"))
        .to eq(%w[2026-12-01 2026-12-04 2026-12-07 2026-12-10])
      expect(dates(rule, "2026-12-05", "2026-12-12", "2026-12-01")).to eq(%w[2026-12-07 2026-12-10])
    end

    it "counts weeks, months and years like next_due_on does after a completion on each date" do
      { "weeks" => 2, "months" => 1, "years" => 1 }.each do |unit, interval|
        rule = described_class.new(interval:, unit:)
        chained = [ Date.new(2027, 1, 31) ]
        while chained.size < 6
          chained << rule.next_due_on(last_completed_on: chained.last)
        end

        expect(rule.dates_between(from: chained.first, to: chained.last, first_on: chained.first)).to eq(chained)
      end
    end

    it "drifts like the real completions: a 31st done on February 28th comes back on the 28th" do
      rule = described_class.new(interval: 1, unit: "months")

      expect(dates(rule, "2027-01-01", "2027-04-30", "2027-01-31"))
        .to eq(%w[2027-01-31 2027-02-28 2027-03-28 2027-04-28])
    end
  end
end
