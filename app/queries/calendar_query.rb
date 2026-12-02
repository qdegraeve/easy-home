# The days of the agenda's month view (UX review v3): what happened and what comes, day by day, for some households.
# Unlike the other query objects it returns entries, not a relation: it adds to the occurrences the dates projected by
# the rules (Recurrence #dates_between), computed in memory (a few dozen tasks over 3 months).
#
#   CalendarQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
#     .call(household_ids: household.id, from: month.beginning_of_month, to: month.end_of_month)
#   => { Date => [Entry, …] }, only the days with something, each day sorted (critical first, then by title)
#
# Kinds of entries:
# - :done, on the day it was done (who: occurrence.completed_by, nil for the rain); :missed and :postponed, on the
#   day it was due;
# - :due, the open occurrence on its due day (late when that day is past);
# - :planned (fixed dates: certain) and :probable (after the last time: if each is done on its day), the next dates
#   after the open one, up to PROJECTION_MONTHS ahead. A late task is projected as if done today, as probable.
# A missed occurrence reopened as late is shown once, as late. A task done on another day than its due day is on the
# day it was done only. The projections of a guest's tasks are not bounded by their access period.
class CalendarQuery
  PROJECTION_MONTHS = 3

  Entry = Data.define(:date, :kind, :task, :occurrence)

  def initialize(tasks: Task.all, occurrences: TaskOccurrence.all)
    @tasks = tasks
    @occurrences = occurrences
  end

  def call(household_ids:, from:, to:, today: Time.zone.today)
    open = open_entries(household_ids, from, to, today)
    entries = without_reopened(closed_entries(household_ids, from, to), open) + open
    entries.group_by(&:date).sort.to_h.transform_values do |day|
      day.sort_by do |entry|
        [ entry.task.critical? ? 0 : 1, I18n.transliterate(entry.task.title).downcase, entry.task.id ]
      end
    end
  end

  private

  def closed_entries(household_ids, from, to)
    range = from.beginning_of_day.in_time_zone..to.end_of_day.in_time_zone
    closed = @occurrences.joins(:task).where(tasks: { household_id: household_ids })
    done = closed.done.where(completed_at: range)
    others = closed.where(status: %w[missed postponed], due_at: range)
    done.or(others).preload(:completed_by, task: :subject).map do |occurrence|
      date = (occurrence.done? ? occurrence.completed_at : occurrence.due_at).to_date
      Entry.new(date:, kind: occurrence.status.to_sym, task: occurrence.task, occurrence:)
    end
  end

  def open_entries(household_ids, from, to, today)
    horizon = [ to, today >> PROJECTION_MONTHS ].min
    open_tasks(household_ids).flat_map do |task|
      occurrence = task.pending_occurrence
      due_on = occurrence.due_at.to_date
      entries = (from..to).cover?(due_on) ? [ Entry.new(date: due_on, kind: :due, task:, occurrence:) ] : []
      entries + projected(task, due_on, today, from, horizon)
    end
  end

  # A flexible task missed then reopened (Tasks::MarkMissed) is still to do on the same day: said once, as late (like
  # "Hier" on the list view).
  def without_reopened(closed, open)
    reopened = open.select { |entry| entry.kind == :due && entry.occurrence.reopened_after_miss? }
      .to_set { |entry| [ entry.task.id, entry.occurrence.due_at ] }
    closed.reject { |entry| entry.kind == :missed && reopened.include?([ entry.task.id, entry.occurrence.due_at ]) }
  end

  # The dates after the open one, as if each were done on its day. A late task, as if done today: its dates are only
  # probable, even on fixed dates (nothing opens until it is done).
  def projected(task, due_on, today, from, to)
    base = [ due_on, today ].max
    return [] if to <= base

    rule = task.recurrence
    kind = rule.is_a?(Recurrence::Fixed) && due_on >= today ? :planned : :probable
    rule.dates_between(from: [ from, base.next_day ].max, to:, first_on: base)
      .map { |date| Entry.new(date:, kind:, task:, occurrence: nil) }
  end

  def open_tasks(household_ids)
    @tasks.where(household_id: household_ids).to_do.preload(:pending_occurrence, :subject)
  end
end
