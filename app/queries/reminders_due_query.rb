# The open occurrences whose reminder is due at `now` (ADR 0017): due today, of an active task with a reminder time,
# not reopened after a miss (its day has passed).
# - The first reminder at the task's time; for a task that must not be missed, a follow-up every hour after it, three
#   notifications at most. None is planned after CUTOFF_MINUTE (22:00 is the last planned one), and none leaves after
#   it but within the few minutes of the run that sends a 22:00 reminder.
# - The counters count for the due day only (sent since its start): an occurrence moved to another day starts again.
# - A late run (an outage) sends what is due once, never a burst: a follow-up waits at least FOLLOW_UP_GAP after the
#   previous one.
# Today and the times are those of the household of the task (ADR 0033): the due day plus minutes, read in its time
# zone, daylight saving included. Timestamps are compared in UTC, as Rails stores them.
class RemindersDueQuery
  MAX_SENT = 3
  CUTOFF_MINUTE = 22 * 60
  # The run that sends a reminder planned at 22:00 may come a few minutes after it.
  CUTOFF_GRACE = 15.minutes
  # Just under an hour: the job runs every 5 minutes, a follow-up leaves at 20:00 or 20:05, not 20:10.
  FOLLOW_UP_GAP = 55.minutes
  # The UTC timestamp of a local timestamp of the household (SQL).
  def self.utc(local)
    "((#{local}) AT TIME ZONE households.time_zone) AT TIME ZONE 'UTC'"
  end

  # Reminders sent for the due day of the occurrence (counters left from another day count for nothing).
  SENT = <<~SQL.squish.freeze
    (CASE WHEN task_occurrences.last_reminded_at >= (#{utc("task_occurrences.due_on::timestamp")})
      THEN task_occurrences.reminders_sent ELSE 0 END)
  SQL
  # Now, as a day of the household.
  TODAY = "((:now::timestamp AT TIME ZONE 'UTC') AT TIME ZONE households.time_zone)::date".freeze
  # The minute of the day of the next reminder: the first one, then one an hour after each one sent.
  NEXT_MINUTE = "tasks.reminder_minute + 60 * #{SENT}".freeze
  # When the next reminder is planned, and when none leaves any more on the due day (UTC).
  NEXT_AT = utc("task_occurrences.due_on + make_interval(mins => #{NEXT_MINUTE})").freeze
  LATEST_AT = utc("task_occurrences.due_on + make_interval(mins => :latest)").freeze

  def initialize(relation = TaskOccurrence.all)
    @relation = relation
  end

  # sent: only when that many reminders were sent for the day (to claim a send atomically).
  def call(now: Time.current, sent: nil)
    @relation.pending.where(reopened_after_miss: false)
      .joins(task: :household).merge(Task.active).where.not(tasks: { reminder_minute: nil })
      .where("task_occurrences.due_on = #{TODAY}", now:)
      .where("#{NEXT_MINUTE} <= :cutoff", cutoff: CUTOFF_MINUTE)
      .where("#{NEXT_AT} <= :now", now:)
      .where("#{LATEST_AT} > :now", latest: CUTOFF_MINUTE + CUTOFF_GRACE.in_minutes.to_i, now:)
      .where(<<~SQL.squish, critical: Task.importances[:critical], max: MAX_SENT, gap: now - FOLLOW_UP_GAP)
        #{SENT} = 0
        OR (tasks.importance = :critical AND #{SENT} < :max AND task_occurrences.last_reminded_at <= :gap)
      SQL
      .then { |relation| sent.nil? ? relation : relation.where("#{SENT} = :sent", sent:) }
  end

  # The number of reminders already sent for the due day of an occurrence.
  def self.sent(occurrence_id)
    TaskOccurrence.joins(task: :household).where(id: occurrence_id).pick(Arel.sql(SENT))
  end
end
