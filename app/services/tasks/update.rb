module Tasks
  # Updates a manual task: title, rhythm (its type too: one-off, every N days, fixed dates), importance, instructions,
  # and the next occurrence date as typed ("Prochaine fois le"). When that date is the one already open, it is left
  # as is: a title or an instruction changed never moves the task (nor, on fixed dates, its weekday after a
  # postponement, nor a flexible task reopened after a miss). Changed:
  # - every N days: a task already done keeps its start date (cancelling all its completions brings it back to its
  #   original date); never done, the typed date becomes its start date;
  # - fixed dates: the typed date becomes the anchor, the whole series moves.
  # A repeating task without an open occurrence (a one-off, or a task done when needed, turned into a repeating one)
  # gets one; a task turned into "quand il le faut" loses its open occurrence.
  class Update
    include Dry::Monads[:result]

    def call(task:, params:)
      # From the task as it is, the params on top: what is not given is kept (the rhythm, its interval…).
      form = TaskForm.from(task)
      form.assign_attributes(params.to_h.with_indifferent_access.except(:suggestion_key))
      return Failure[:invalid, form] unless form.valid?

      ActiveRecord::Base.transaction do
        task.lock!
        pending = task.occurrences.pending.first
        was_on_demand = task.on_demand?
        date_kept = pending && pending.due_at.to_date == form.due_on && same_rule?(task, form)
        task.update!(changes_for(task, form, date_kept))
        pending = move_open_occurrence(task, pending, form.due_on, was_on_demand) unless date_kept
        restart_reminders(pending) if pending && task.saved_change_to_reminder_minute?
      end

      Success(task)
    end

    private

    def changes_for(task, form, date_kept)
      changes = form.task_attributes.except(:suggestion_key)
      config = changes[:recurrence_config]
      if task.sliding? && form.sliding? && (date_kept || task.occurrences.done.exists?)
        config["start_on"] = task.recurrence_config["start_on"]
      elsif task.fixed? && form.fixed? && date_kept
        config.merge!(task.recurrence_config.slice("anchor_on", "day"))
      end
      changes
    end

    # The same type and, on fixed dates, the same step and days: only then does an unchanged date keep the open
    # occurrence and the anchor (every other week turned into every month on the same date starts from that date).
    def same_rule?(task, form)
      return false unless task.recurrence_type == form.recurrence_type
      return true unless task.fixed?

      config = form.task_attributes[:recurrence_config].merge(task.recurrence_config.slice("anchor_on"))
      before = task.recurrence
      after = Recurrence.build(type: "fixed", config:)
      [ before.interval, before.unit, before.weekdays ] == [ after.interval, after.unit, after.weekdays ]
    end

    # A new reminder time is a new reminder: sent at that time, even when the former one was already sent today.
    def restart_reminders(pending)
      pending.update!(reminders_sent: 0, last_reminded_at: nil)
    end

    # A new due date can be missed again, once (Tasks::MarkMissed); its reminders start again (RemindersDueQuery
    # counts those of the due day only). Returns the open occurrence left, if any. A task done when needed gets one
    # whatever its new dated rhythm; a one-off already done is not opened again.
    def move_open_occurrence(task, pending, due_on, was_on_demand)
      unless task.recurrence.dated? # now done when needed: no due date left
        pending&.destroy!
        return nil
      end

      if pending
        pending.tap { _1.update!(due_at: task.first_due_at!(due_on), reopened_after_miss: false) }
      elsif task.active? && (was_on_demand || !task.once?)
        task.occurrences.create!(due_at: task.first_due_at!(due_on))
      end
    end
  end
end
