module Tasks
  # "Fait" on a task done when needed (Recurrence::OnDemand): it has no open occurrence, so the completion is recorded
  # directly as a done line of the journal, due the day it was done. Under the task lock, once a day, on an active task
  # only, like Tasks::Complete. Undone from its day like any completion (Tasks::CancelCompletion).
  #
  # Done another day ("I did it, but forgot to say so"): done_on, today by default, never in the future nor more than a
  # year ago (Tasks::Complete::MAX_DAYS_AGO), on a day it was not done yet; at noon, the hour is unknown.
  class RecordDone
    include Dry::Monads[:result, :do]

    def call(task:, user:, done_on: nil)
      day = done_on || Time.zone.today
      occurrence = ActiveRecord::Base.transaction do
        task.lock!
        yield ensure_recordable(task, day)

        completed_at = day == Time.zone.today ? Time.current : day.in_time_zone.middle_of_day
        task.occurrences.create!(
          status: :done,
          due_at: completed_at.beginning_of_day,
          completed_at:,
          completed_by: user
        )
      end

      Success(occurrence)
    end

    private

    def ensure_recordable(task, day)
      today = Time.zone.today
      return Failure[:not_on_demand, task] unless task.on_demand?
      return Failure[:inactive, task] unless task.active?
      return Failure[:future_day, task] if day > today
      return Failure[:too_old, task] if day < today - Tasks::Complete::MAX_DAYS_AGO
      return Failure[:already_done_today, task] if day == today && task.occurrences.done_on?(day)
      return Failure[:already_done_that_day, task] if task.occurrences.done_on?(day)

      Success(task)
    end
  end
end
