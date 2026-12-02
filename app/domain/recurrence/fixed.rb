module Recurrence
  # Fixed recurrence ("à jour fixe"): the dates of a rule, whatever happens. An anchor (the first date, "prochaine fois
  # le") and a step of:
  # - N weeks, on some days of the week (the bins every other Tuesday; the pool on Monday, Wednesday and Saturday).
  #   The weekdays are ISO (Monday = 1); without them, the weekday of the anchor. An anchor outside the chosen days
  #   stands for the first chosen day after it, and the weeks are counted from the week (Monday to Sunday) of that
  #   first date: every other week, the weeks 0, 2, 4…;
  # - N months, on the day of the month of the anchor (the 31st falls on the last day of a shorter month);
  # - N years (the cyclone season every November 1st: the day of the year comes from the anchor; February 29 falls on
  #   the 28th the other years).
  # In months and years, `day` keeps the wanted day of the month when the anchor is a date pushed back to the end of a
  # shorter month (Task#first_due_at! makes the first due date the anchor: November 30th for a 31st).
  # Done early, late or postponed, the next one is the first date of the rule after the last due date or completion; a
  # missed date is never caught up (see Tolerance.after_miss).
  class Fixed
    UNITS = { "weeks" => 1..52, "months" => 1..12, "years" => 1..10 }.freeze
    WEEKDAYS = 1..7

    DAYS = 1..31

    attr_reader :anchor_on, :interval, :unit, :weekdays, :day

    def initialize(anchor_on:, interval:, unit:, weekdays: nil, day: nil)
      raise InvalidConfig, "anchor_on must be a Date, got #{anchor_on.inspect}" unless anchor_on.is_a?(Date)
      raise InvalidConfig, "unit must be one of #{UNITS.keys}, got #{unit.inspect}" unless UNITS.key?(unit.to_s)
      unless interval.is_a?(Integer) && UNITS.fetch(unit.to_s).cover?(interval)
        raise InvalidConfig, "interval must be an integer in #{UNITS.fetch(unit.to_s)}, got #{interval.inspect}"
      end

      @anchor_on = anchor_on
      @interval = interval
      @unit = unit.to_s
      @weekdays = build_weekdays(weekdays)
      @day = build_day(day)
      @first_on = weeks? ? first_chosen_day : anchor_on
    end

    # The first date of the rule strictly after the last due date and the last completion (the one just closed), and
    # not before not_before. With neither, the first date not before not_before (the first date of the rule when it is
    # still ahead).
    def next_due_at(last_completed_at:, last_due_on: nil, not_before: nil)
      after = [ last_due_on, last_completed_at&.to_date ].compact.max
      floor = [ after&.next_day, not_before ].compact.max
      first_on_or_after(floor || anchor_on).in_time_zone
    end

    # first_on (a date of the rule, or a postponed one), then the dates of the rule after it.
    def dates_between(from:, to:, first_on:)
      dates = []
      date = first_on
      while date <= to
        dates << date if date >= from
        date = first_on_or_after(date.next_day)
      end
      dates
    end

    # Days between two dates, on average: 3 times a week gives 2 (1 day of tolerance, Tolerance).
    def period_days
      case unit
      when "weeks" then (7.0 * interval / weekdays.size).round
      when "months" then 30 * interval
      else 365 * interval
      end
    end

    def dated?
      true
    end

    def weeks?
      unit == "weeks"
    end

    def months?
      unit == "months"
    end

    private

    def build_weekdays(weekdays)
      return [ anchor_on.cwday ] if weekdays.nil?
      raise InvalidConfig, "weekdays only go with weeks, got #{unit.inspect}" unless weeks?
      days_valid = weekdays.all? { |day| day.is_a?(Integer) && WEEKDAYS.cover?(day) } if weekdays.is_a?(Array)
      unless days_valid && weekdays.any?
        raise InvalidConfig, "weekdays must be a non empty array of integers in #{WEEKDAYS}, got #{weekdays.inspect}"
      end

      weekdays.uniq.sort
    end

    def build_day(day)
      return (anchor_on.day unless weeks?) if day.nil?
      raise InvalidConfig, "day only goes with months and years, got #{unit.inspect}" if weeks?
      raise InvalidConfig, "day must be an integer in #{DAYS}, got #{day.inspect}" unless day.in?(DAYS)

      day
    end

    # The anchor, or the first chosen day of the week after it.
    def first_chosen_day
      (0..6).map { |days| anchor_on + days }.find { |date| weekdays.include?(date.cwday) }
    end

    def first_on_or_after(day)
      day = [ day, @first_on ].max
      weeks? ? first_weekly_on_or_after(day) : first_dated_on_or_after(day)
    end

    # The chosen days of the cycle (N weeks from a Monday) that holds the day, else those of the next cycle: all after.
    def first_weekly_on_or_after(day)
      cycle_days = 7 * interval
      first_monday = @first_on.beginning_of_week(:monday)
      cycle = (day - first_monday).to_i / cycle_days

      [ cycle, cycle + 1 ].each do |index|
        monday = first_monday + (cycle_days * index)
        found = weekdays.map { |weekday| monday + (weekday - 1) }.find { |date| date >= day }
        return found if found
      end
    end

    # Months and years: the k-th date falls k steps after the month of the anchor, on the wanted day, or on the last
    # day of a shorter month (a 31st pushed back to the 30th comes back to the 31st).
    def first_dated_on_or_after(from)
      months_apart = ((from.year * 12) + from.month) - ((anchor_on.year * 12) + anchor_on.month)
      index = [ (months_apart / months_per_step) - 1, 0 ].max
      index += 1 while dated_at(index) < from
      dated_at(index)
    end

    def dated_at(index)
      month = anchor_on.beginning_of_month >> (months_per_step * index)
      month.change(day: [ day, month.end_of_month.day ].min)
    end

    def months_per_step
      months? ? interval : 12 * interval
    end
  end
end
