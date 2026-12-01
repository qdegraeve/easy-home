require "rails_helper"

RSpec.describe Recurrence::Fixed do
  def fixed(anchor_on, interval, unit, weekdays: nil)
    described_class.new(anchor_on:, interval:, unit:, weekdays:)
  end

  def next_due_on(rule, last_completed_on: nil, last_due_on: nil, not_before: nil)
    rule.next_due_at(last_completed_at: last_completed_on&.in_time_zone, last_due_on:, not_before:).to_date
  end

  # The yellow bin, every other Tuesday from Tuesday December 1st 2026.
  let(:bins) { fixed(Date.new(2026, 12, 1), 2, "weeks") }

  describe "every N weeks" do
    it "opens on the anchor when nothing happened yet, even with an earlier floor" do
      expect(next_due_on(bins)).to eq(Date.new(2026, 12, 1))
      expect(next_due_on(bins, not_before: Date.new(2026, 11, 20))).to eq(Date.new(2026, 12, 1))
    end

    it "keeps the weekday of the anchor, two weeks later after a completion on the day, early or late" do
      { Date.new(2026, 12, 1) => Date.new(2026, 12, 15),   # on the day
        Date.new(2026, 11, 30) => Date.new(2026, 12, 15),  # the evening before
        Date.new(2026, 12, 3) => Date.new(2026, 12, 15) }  # two days late
        .each do |done_on, expected|
          expect(next_due_on(bins, last_completed_on: done_on, last_due_on: Date.new(2026, 12, 1))).to eq(expected)
        end
    end

    it "comes back to the rule after a postponed date done the next day" do
      expect(next_due_on(bins, last_completed_on: Date.new(2026, 12, 2), last_due_on: Date.new(2026, 12, 2)))
        .to eq(Date.new(2026, 12, 15))
    end

    it "skips the dates before the floor: a missed collection is not caught up" do
      expect(next_due_on(bins, last_due_on: Date.new(2026, 12, 1), not_before: Date.new(2026, 12, 2)))
        .to eq(Date.new(2026, 12, 15))
      expect(next_due_on(bins, last_due_on: Date.new(2026, 12, 1), not_before: Date.new(2027, 1, 20)))
        .to eq(Date.new(2027, 1, 26))
    end

    it "steps over the end of the year and keeps a weekly rule on its weekday" do
      weekly = fixed(Date.new(2026, 12, 29), 1, "weeks")

      expect(next_due_on(weekly, last_due_on: Date.new(2026, 12, 29))).to eq(Date.new(2027, 1, 5))
      expect(next_due_on(weekly, not_before: Date.new(2027, 3, 4)).wday).to eq(Date.new(2026, 12, 29).wday)
    end

    it "opens a past anchor on its first date not before the floor" do
      past = fixed(Date.new(2026, 10, 6), 2, "weeks")

      expect(next_due_on(past, not_before: Date.new(2026, 11, 16))).to eq(Date.new(2026, 11, 17))
      expect(next_due_on(past, not_before: Date.new(2026, 11, 17))).to eq(Date.new(2026, 11, 17))
    end
  end

  describe "every N years" do
    let(:cyclone_season) { fixed(Date.new(2026, 11, 1), 1, "years") }

    it "comes back on the same day the next year, done early, on the day or late" do
      [ Date.new(2026, 10, 25), Date.new(2026, 11, 1), Date.new(2026, 11, 10) ].each do |done_on|
        expect(next_due_on(cyclone_season, last_completed_on: done_on, last_due_on: Date.new(2026, 11, 1)))
          .to eq(Date.new(2027, 11, 1))
      end
    end

    it "every other year, and over several years without anything done" do
      every_two = fixed(Date.new(2026, 5, 1), 2, "years")

      expect(next_due_on(every_two, last_due_on: Date.new(2026, 5, 1))).to eq(Date.new(2028, 5, 1))
      expect(next_due_on(every_two, not_before: Date.new(2031, 6, 1))).to eq(Date.new(2032, 5, 1))
    end

    it "falls on February 28th the years without a 29th, then back on the 29th" do
      leap = fixed(Date.new(2028, 2, 29), 1, "years")

      expect(next_due_on(leap, last_due_on: Date.new(2028, 2, 29))).to eq(Date.new(2029, 2, 28))
      expect(next_due_on(leap, not_before: Date.new(2031, 3, 1))).to eq(Date.new(2032, 2, 29))
    end
  end

  describe "every N weeks, on some days" do
    # The pool on Monday, Wednesday and Saturday, from Monday November 30th 2026.
    let(:pool) { fixed(Date.new(2026, 11, 30), 1, "weeks", weekdays: [ 6, 1, 3 ]) }

    def dates(rule, count, from: nil)
      count.times.each_with_object([]) do |_, found|
        found << next_due_on(rule, last_due_on: found.last, not_before: found.empty? ? from : nil)
      end
    end

    it "goes through the chosen days of each week, in order" do
      expect(dates(pool, 7)).to eq(
        [ Date.new(2026, 11, 30), Date.new(2026, 12, 2), Date.new(2026, 12, 5),
          Date.new(2026, 12, 7), Date.new(2026, 12, 9), Date.new(2026, 12, 12), Date.new(2026, 12, 14) ]
      )
    end

    it "crosses a week over two months and two years" do
      year_end = fixed(Date.new(2026, 12, 28), 1, "weeks", weekdays: [ 1, 3, 6 ])

      expect(dates(year_end, 4)).to eq(
        [ Date.new(2026, 12, 28), Date.new(2026, 12, 30), Date.new(2027, 1, 2), Date.new(2027, 1, 4) ]
      )
    end

    it "every other week, only on the weeks of the rule" do
      # Tuesday and Thursday, every other week, from Tuesday December 1st 2026.
      rule = fixed(Date.new(2026, 12, 1), 2, "weeks", weekdays: [ 2, 4 ])

      expect(dates(rule, 5)).to eq(
        [ Date.new(2026, 12, 1), Date.new(2026, 12, 3), Date.new(2026, 12, 15), Date.new(2026, 12, 17),
          Date.new(2026, 12, 29) ]
      )
      expect(next_due_on(rule, not_before: Date.new(2026, 12, 8))).to eq(Date.new(2026, 12, 15))
      expect(next_due_on(rule, not_before: Date.new(2026, 12, 16))).to eq(Date.new(2026, 12, 17))
      expect(next_due_on(rule, not_before: Date.new(2027, 6, 2))).to eq(Date.new(2027, 6, 3))
    end

    it "opens an anchor outside the chosen days on the next chosen day, and counts the weeks from there" do
      # Chosen on a Sunday: Mondays every other week, from the next day.
      sunday = fixed(Date.new(2026, 12, 6), 2, "weeks", weekdays: [ 1 ])
      expect(dates(sunday, 3)).to eq([ Date.new(2026, 12, 7), Date.new(2026, 12, 21), Date.new(2027, 1, 4) ])

      # Chosen on a Tuesday: the Wednesday and the Saturday of that week come first.
      tuesday = fixed(Date.new(2026, 12, 1), 1, "weeks", weekdays: [ 1, 3, 6 ])
      expect(dates(tuesday, 3)).to eq([ Date.new(2026, 12, 2), Date.new(2026, 12, 5), Date.new(2026, 12, 7) ])
    end

    it "goes on from the date done early, on the day or late, never twice the same day" do
      { Date.new(2026, 12, 1) => Date.new(2026, 12, 5),  # Wednesday's done on Tuesday
        Date.new(2026, 12, 2) => Date.new(2026, 12, 5),  # on the day
        Date.new(2026, 12, 4) => Date.new(2026, 12, 5),  # two days late
        Date.new(2026, 12, 5) => Date.new(2026, 12, 7) } # so late that Saturday's is done too
        .each do |done_on, expected|
          expect(next_due_on(pool, last_completed_on: done_on, last_due_on: Date.new(2026, 12, 2))).to eq(expected)
        end
    end

    it "comes back to the rule after a postponed date done the next day" do
      expect(next_due_on(pool, last_completed_on: Date.new(2026, 12, 3), last_due_on: Date.new(2026, 12, 3)))
        .to eq(Date.new(2026, 12, 5))
    end

    it "skips the missed dates: never caught up" do
      expect(next_due_on(pool, last_due_on: Date.new(2026, 12, 2), not_before: Date.new(2026, 12, 3)))
        .to eq(Date.new(2026, 12, 5))
      expect(next_due_on(pool, last_due_on: Date.new(2026, 12, 2), not_before: Date.new(2027, 3, 2)))
        .to eq(Date.new(2027, 3, 3))
    end

    it "keeps the weekday of the anchor without chosen days, and sorts the chosen ones" do
      expect(fixed(Date.new(2026, 12, 1), 2, "weeks").weekdays).to eq([ 2 ])
      expect(pool.weekdays).to eq([ 1, 3, 6 ])
      expect(fixed(Date.new(2026, 11, 30), 1, "weeks", weekdays: [ 3, 3 ]).weekdays).to eq([ 3 ])
    end

    it "has a period of the days between two dates on average, for the tolerance" do
      expect(pool.period_days).to eq(2)
      expect(fixed(Date.new(2026, 12, 1), 2, "weeks", weekdays: [ 2, 4 ]).period_days).to eq(7)
      expect(fixed(Date.new(2026, 12, 1), 1, "weeks", weekdays: (1..7).to_a).period_days).to eq(1)
      expect(Tolerance.grace_days(importance: "flexible", recurrence: pool)).to eq(1)
    end
  end

  describe "every N months" do
    let(:filter) { fixed(Date.new(2026, 12, 15), 1, "months") }

    it "comes back on the same day of the month, done early, on the day or late" do
      [ Date.new(2026, 12, 10), Date.new(2026, 12, 15), Date.new(2026, 12, 20) ].each do |done_on|
        expect(next_due_on(filter, last_completed_on: done_on, last_due_on: Date.new(2026, 12, 15)))
          .to eq(Date.new(2027, 1, 15))
      end
    end

    it "every 3 months, over the end of the year and over months without anything done" do
      quarterly = fixed(Date.new(2026, 11, 5), 3, "months")

      expect(next_due_on(quarterly, last_due_on: Date.new(2026, 11, 5))).to eq(Date.new(2027, 2, 5))
      expect(next_due_on(quarterly, not_before: Date.new(2027, 6, 1))).to eq(Date.new(2027, 8, 5))
      expect(next_due_on(quarterly, not_before: Date.new(2027, 8, 5))).to eq(Date.new(2027, 8, 5))
    end

    it "falls on the last day of a shorter month, then back on the 31st" do
      end_of_month = fixed(Date.new(2027, 1, 31), 1, "months")

      expect(next_due_on(end_of_month, last_due_on: Date.new(2027, 1, 31))).to eq(Date.new(2027, 2, 28))
      expect(next_due_on(end_of_month, last_due_on: Date.new(2027, 2, 28))).to eq(Date.new(2027, 3, 31))
      expect(next_due_on(end_of_month, last_due_on: Date.new(2027, 3, 31))).to eq(Date.new(2027, 4, 30))
      expect(next_due_on(end_of_month, not_before: Date.new(2027, 3, 1))).to eq(Date.new(2027, 3, 31))
    end

    it "keeps the wanted day given apart from an anchor pushed back to the end of a month" do
      rule = described_class.new(anchor_on: Date.new(2026, 11, 30), interval: 1, unit: "months", day: 31)

      expect(next_due_on(rule)).to eq(Date.new(2026, 11, 30))
      expect(next_due_on(rule, last_due_on: Date.new(2026, 11, 30))).to eq(Date.new(2026, 12, 31))
      expect(next_due_on(rule, last_due_on: Date.new(2027, 1, 31))).to eq(Date.new(2027, 2, 28))

      leap = described_class.new(anchor_on: Date.new(2029, 2, 28), interval: 1, unit: "years", day: 29)
      expect(next_due_on(leap, not_before: Date.new(2031, 3, 1))).to eq(Date.new(2032, 2, 29))
    end

    it "skips the missed months" do
      expect(next_due_on(filter, last_due_on: Date.new(2026, 12, 15), not_before: Date.new(2027, 4, 16)))
        .to eq(Date.new(2027, 5, 15))
    end
  end

  it "returns the start of the local day" do
    due_at = bins.next_due_at(last_completed_at: nil)

    expect(due_at).to eq(Time.zone.parse("2026-12-01 00:00"))
    expect(due_at.time_zone).to eq(Time.zone)
  end

  it "has a period for the tolerance, and due dates" do
    expect(bins.period_days).to eq(14)
    expect(fixed(Date.new(2026, 11, 1), 2, "months").period_days).to eq(60)
    expect(fixed(Date.new(2026, 11, 1), 1, "years").period_days).to eq(365)
    expect(bins).to be_dated
  end

  it "refuses an invalid rule" do
    expect { fixed("2026-12-01", 2, "weeks") }.to raise_error(Recurrence::InvalidConfig)
    expect { fixed(Date.new(2026, 12, 1), 2, "days") }.to raise_error(Recurrence::InvalidConfig)
    expect { fixed(Date.new(2026, 12, 1), 13, "months") }.to raise_error(Recurrence::InvalidConfig)
    expect { fixed(Date.new(2026, 12, 1), 0, "weeks") }.to raise_error(Recurrence::InvalidConfig)
    expect { fixed(Date.new(2026, 12, 1), 53, "weeks") }.to raise_error(Recurrence::InvalidConfig)
    expect { fixed(Date.new(2026, 12, 1), 11, "years") }.to raise_error(Recurrence::InvalidConfig)
    [ [], [ 0 ], [ 8 ], [ "1" ], "1" ].each do |weekdays|
      expect { fixed(Date.new(2026, 12, 1), 1, "weeks", weekdays:) }.to raise_error(Recurrence::InvalidConfig)
    end
    expect { fixed(Date.new(2026, 12, 1), 1, "months", weekdays: [ 1 ]) }.to raise_error(Recurrence::InvalidConfig)
    [ [ "weeks", 1 ], [ "months", 0 ], [ "months", 32 ], [ "months", "31" ] ].each do |unit, day|
      expect { described_class.new(anchor_on: Date.new(2026, 12, 1), interval: 1, unit:, day:) }
        .to raise_error(Recurrence::InvalidConfig)
    end
  end

  it "is built from the task config" do
    rule = Recurrence.build(type: "fixed", config: { "anchor_on" => "2026-12-01", "interval" => 2, "unit" => "weeks" })

    expect(rule).to have_attributes(anchor_on: Date.new(2026, 12, 1), interval: 2, unit: "weeks")

    config = { "anchor_on" => "2026-11-30", "interval" => 1, "unit" => "weeks", "weekdays" => [ 1, 3, 6 ] }
    expect(Recurrence.build(type: "fixed", config:).weekdays).to eq([ 1, 3, 6 ])
  end

  describe "#dates_between" do
    def dates(rule, from, to, first_on)
      rule.dates_between(from: Date.parse(from), to: Date.parse(to), first_on: Date.parse(first_on)).map(&:iso8601)
    end

    it "gives first_on then the dates of the rule, within the range" do
      expect(dates(bins, "2026-12-01", "2026-12-31", "2026-12-01")).to eq(%w[2026-12-01 2026-12-15 2026-12-29])
      expect(dates(bins, "2026-12-10", "2026-12-31", "2026-12-01")).to eq(%w[2026-12-15 2026-12-29])
      expect(dates(bins, "2026-12-02", "2026-12-14", "2026-12-01")).to eq([])
    end

    it "goes over the end of a month on some days of the week" do
      pool = fixed(Date.new(2026, 11, 30), 1, "weeks", weekdays: [ 1, 3, 6 ])

      expect(dates(pool, "2026-12-26", "2027-01-04", "2026-11-30"))
        .to eq(%w[2026-12-26 2026-12-28 2026-12-30 2027-01-02 2027-01-04])
    end

    it "starts from a postponed date outside the rule, then comes back to the rule" do
      expect(dates(bins, "2026-12-01", "2026-12-31", "2026-12-02")).to eq(%w[2026-12-02 2026-12-15 2026-12-29])
    end

    it "keeps the 31st in months, on the last day of a shorter month" do
      rule = described_class.new(anchor_on: Date.new(2027, 1, 31), interval: 1, unit: "months")

      expect(dates(rule, "2027-01-01", "2027-04-30", "2027-01-31"))
        .to eq(%w[2027-01-31 2027-02-28 2027-03-31 2027-04-30])
    end

    it "gives one date a year in years" do
      cyclone = fixed(Date.new(2026, 11, 1), 1, "years")

      expect(dates(cyclone, "2026-11-01", "2029-01-01", "2026-11-01")).to eq(%w[2026-11-01 2027-11-01 2028-11-01])
    end

    it "is nothing when the range ends before first_on" do
      expect(dates(bins, "2026-11-01", "2026-11-30", "2026-12-01")).to eq([])
    end

    it "matches next_due_at done on each date, for every rhythm" do
      [
        bins,
        fixed(Date.new(2026, 11, 30), 2, "weeks", weekdays: [ 2, 5, 7 ]),
        described_class.new(anchor_on: Date.new(2026, 12, 31), interval: 2, unit: "months"),
        fixed(Date.new(2028, 2, 29), 1, "years")
      ].each do |rule|
        first_on = rule.next_due_at(last_completed_at: nil).to_date
        chained = [ first_on ]
        chained << next_due_on(rule, last_completed_on: chained.last, last_due_on: chained.last) while chained.size < 8

        expect(rule.dates_between(from: first_on, to: chained.last, first_on:)).to eq(chained)
      end
    end
  end
end
