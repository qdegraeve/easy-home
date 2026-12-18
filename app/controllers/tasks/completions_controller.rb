module Tasks
  # "Fait" on a task done when needed (Recurrence::OnDemand): recorded in the journal (Tasks::RecordDone). Back to the
  # list it was done from, or, from its sheet, as "Fait" does for a dated task (TaskSheetReturn).
  class CompletionsController < ApplicationController
    include TaskSheetReturn
    include DoneOnParam

    # "Un autre jour" (the menu of "Fait"): the day it was done, in the dialog over the page.
    def new
      @task = find_task
      today = Time.zone.today
      @days = (today - Tasks::Complete::MAX_DAYS_AGO)..today
    end

    def create
      task = find_task
      return redirect_after_occurrence_change(task, t(".invalid_day")) if invalid_done_on?

      result = Tasks::RecordDone.new.call(task:, user: Current.user, done_on:)

      notice = result.success? ? done_notice(task) : t(".#{result.failure.first}")
      flash[:undo_ids] = [ result.value!.id ] if result.success?
      redirect_after_occurrence_change(task, notice)
    end

    private

    def find_task
      task = policy_scope(Task).find(params[:task_id])
      authorize task, :record_done?
      use_time_zone_of!(task.household)
      task
    end

    def done_notice(task)
      return t("task_occurrences.completions.create.success_without_subject", title: task.title) unless task.subject

      t("task_occurrences.completions.create.success", title: task.title, subject: task.subject.name)
    end
  end
end
