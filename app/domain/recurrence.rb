# Recurrence engine: plain Ruby, no ActiveRecord. Computes the next due date of a task
# (docs/conception/equipements-et-taches.md).
#
# Common interface:
# - #next_due_on(last_completed_on:, last_due_on: nil, not_before: nil): the due date (Date, a day of the household)
#   of the occurrence to open after the last closed one, or nil when there is none left.
#   last_completed_on: the day of the last "done" (nil if never done); last_due_on: due date of the last done or
#   missed occurrence; not_before: earliest acceptable day (only Fixed uses it, to skip the past dates of its rule).
#   All are days of the household's time zone: the engine knows no time zone (ADR 0033).
# - #period_days: approximate length of a period (tolerance), nil without one.
# - #dated?: whether the task has due dates (not "quand il le faut", Recurrence::OnDemand).
# - #dates_between(from:, to:, first_on:): the dates in from..to of the series that starts on first_on (the open
#   occurrence, or the day it is done) and goes on by the rule, each done on its day: certain for Fixed, probable for
#   Sliding (the calendar, CalendarQuery). Once: first_on alone; OnDemand: none.
# What happens after a miss depends on the rule and the importance: Tolerance.after_miss.
module Recurrence
  class InvalidConfig < ArgumentError; end

  # Builds the rule from Task#recurrence_type and Task#recurrence_config (string or symbol keys, ISO 8601 dates).
  def self.build(type:, config:)
    config = config.to_h.transform_keys(&:to_s)

    case type.to_s
    when "sliding"
      Sliding.new(interval: config["interval"], unit: config.fetch("unit", "days"), start_on: date(config["start_on"]))
    when "once" then Once.new(due_on: date(config["due_on"]))
    when "on_demand" then OnDemand.new
    when "fixed"
      Fixed.new(
        anchor_on: date(config["anchor_on"]),
        interval: config["interval"],
        unit: config["unit"],
        weekdays: config["weekdays"],
        day: config["day"]
      )
    else raise InvalidConfig, "Unknown recurrence type: #{type.inspect}"
    end
  end

  def self.date(value)
    case value
    when nil, Date then value
    when String then Date.iso8601(value)
    else raise InvalidConfig, "Invalid date: #{value.inspect}"
    end
  rescue Date::Error
    raise InvalidConfig, "Invalid date: #{value.inspect}"
  end
end
