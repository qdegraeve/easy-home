module TaskOccurrences
  # Several occurrences at once: a watering line ("Arroser · 4"), maybe another day, and the "Annuler" of a toast. Back
  # to the page of the line (return_to: the week, a day, what is late), else the agenda.
  class BatchCompletionsController < ApplicationController
    include DoneOnParam

    # "Un autre jour" (the menu of "Arroser tout"): the day they were done, in the dialog over the page.
    def new
      @occurrences = find_occurrences
      return redirect_to(back_path, notice: t(".none_selected"), status: :see_other) if @occurrences.empty?

      @days = TaskOccurrence.done_on_days_of(@occurrences)
    end

    def create
      occurrences = find_occurrences
      return redirect_to(today_watering_path, notice: t(".none_selected"), status: :see_other) if occurrences.empty?
      return redirect_to(back_path, notice: t(".invalid_day"), status: :see_other) if invalid_done_on?

      result = Tasks::CompleteMany.new.call(occurrences:, user: Current.user, done_on:)

      if result.success?
        done = result.value!
        flash[:undo_ids] = done.map(&:id)
        redirect_to back_path, notice: completed_notice(done), status: :see_other
      else
        redirect_to back_path, notice: t(".nothing_done"), status: :see_other
      end
    end

    def destroy
      result = Tasks::CancelMany.new.call(occurrences: find_occurrences)

      notice = result.success? ? t(".success", count: result.value!.size) : t(".nothing_cancelled")
      redirect_back_or_to today_path, notice:, status: :see_other
    end

    private

    def find_occurrences
      policy_scope(TaskOccurrence).where(id: Array(params[:occurrence_ids])).includes(task: :subject)
        .order(:due_at, :id).to_a.each { |occurrence| authorize occurrence, :complete? }
    end

    def back_path
      helpers.safe_return_path(params[:return_to]) || today_path
    end

    def completed_notice(done)
      key = done.all? { |occurrence| occurrence.task.watering? } ? ".waterings" : ".tasks"
      t(key, count: done.size)
    end
  end
end
