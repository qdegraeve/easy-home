module Tasks
  # Marks an occurrence as done and creates the next one from the task's recurrence (none for a one-off task). The
  # task is locked: a double tap, or a concurrent archive, is serialized and the second one gets a Failure. One
  # completion per day: doing the same task twice on the same day changes nothing to the recurrence and would skew
  # the log. The rain completes a watering too (Plants::RecordRain): no user then. Its reminder, if sent, leaves the
  # phones (Notifications::DismissReminder, ADR 0021).
  #
  # Done another day ("I did it, but forgot to say so"): done_on, today by default, never in the future, more than a
  # year ago, nor on or before the last completion; the recurrence goes on from that day.
  # - Never on or before a postponement, which moved the task from that day (today excepted: done after it). A task
  #   done on its day
  #   (Task#done_on_its_day?, the bins) is done from the day before its date (taken out the evening before), never
  #   earlier.
  # - Its miss can be caught up (Task#catchable?) with an explicit done_on: the missed occurrence becomes done, from
  #   the evening before its date to the day before the next one, which stays. A stale "Fait" without one (a page or
  #   a notification of the missed day) is refused: the day it was done is asked on the sheet.
  # - An occurrence reopened after a miss and done before the day the miss was noted was not missed: the miss becomes
  #   the completion, the open occurrence goes away.
  class Complete
    include Dry::Monads[:result, :do]

    MAX_DAYS_AGO = 365

    def call(occurrence:, user:, source: :manual, done_on: nil)
      day = done_on || Time.zone.today
      open_occurrence = nil
      occurrence = ActiveRecord::Base.transaction do
        task = occurrence.task
        task.lock!
        occurrence = task.still_open(occurrence.reload)
        yield ensure_open(task, occurrence, day_given: !done_on.nil?)
        yield ensure_valid_day(task, occurrence, day)

        open_occurrence = occurrence if occurrence.pending?
        complete!(task, occurrence, done_on: day, user:, source:)
      end
      Notifications::DismissReminder.new.call(occurrence: open_occurrence) if open_occurrence

      Success(occurrence)
    end

    private

    def ensure_open(task, occurrence, day_given:)
      return Failure[:inactive, occurrence] unless task.active?
      if task.catchable?(occurrence)
        return day_given ? Success(occurrence) : Failure[:day_to_give, occurrence]
      end
      return Failure[:missed, occurrence] if occurrence.missed?
      return Failure[:not_pending, occurrence] unless occurrence.pending?

      Success(occurrence)
    end

    def ensure_valid_day(task, occurrence, done_on)
      today = Time.zone.today
      last_done_on = last_on(task.occurrences.done)
      last_postponed_on = last_on(task.occurrences.postponed)

      return Failure[:future_day, occurrence] if done_on > today
      return Failure[:too_old, occurrence] if done_on < today - MAX_DAYS_AGO
      return Failure[:already_done_today, occurrence] if done_on == today && last_done_on == today
      return Failure[:before_last_done, occurrence] if last_done_on && done_on <= last_done_on
      if last_postponed_on && done_on <= last_postponed_on && done_on != today
        return Failure[:before_last_postponed, occurrence]
      end
      return Failure[:not_yet_due, occurrence] if task.done_on_its_day? && done_on < occurrence.due_at.to_date.prev_day
      return Failure[:after_next, occurrence] if occurrence.missed? && after_next?(task, done_on)

      Success(occurrence)
    end

    def last_on(occurrences)
      occurrences.maximum(:completed_at)&.in_time_zone&.to_date
    end

    # A caught up miss is done before the next date of its task, which then stays the same.
    def after_next?(task, done_on)
      next_due_at = task.pending_occurrence&.due_at
      next_due_at.present? && done_on >= next_due_at.to_date
    end

    def complete!(task, occurrence, done_on:, user:, source:)
      completed_at = completed_at_on(done_on)
      return catch_up!(occurrence, completed_at:, user:, source:) if occurrence.missed?

      noted_miss = noted_miss_before(task, occurrence, done_on)
      if noted_miss
        occurrence.destroy!
        occurrence = noted_miss
      end
      occurrence.update!(status: :done, completed_at:, completed_by: user, source:)
      next_due_at = task.recurrence.next_due_at(
        last_completed_at: completed_at,
        last_due_on: occurrence.due_at.to_date,
        not_before: Time.zone.today - task.grace_days.to_i
      )
      # Done days ago, the next one may be due already: late, never missed at once (Tolerance.earliest).
      task.occurrences.create!(due_at: task.due_within_tolerance(next_due_at)) if next_due_at
      occurrence
    end

    def catch_up!(occurrence, completed_at:, user:, source:)
      occurrence.update!(status: :done, completed_at:, completed_by: user, source:)
      occurrence
    end

    # The miss of a reopened occurrence, when it was done before the day the miss was noted.
    def noted_miss_before(task, occurrence, done_on)
      return unless occurrence.reopened_after_miss?

      miss = task.occurrences.missed.where(due_at: occurrence.due_at).order(:completed_at).last
      miss if miss && done_on < miss.completed_at.in_time_zone.to_date
    end

    # Now when done today, else the middle of that day: the hour is unknown.
    def completed_at_on(done_on)
      done_on == Time.zone.today ? Time.current : done_on.in_time_zone.middle_of_day
    end
  end
end
