# The next dates of the rhythm as typed in the task form (UX review v3, "aperçu des trois prochaines dates"): the
# engine computes them on the server, no date logic in JavaScript. Reads nothing of the household: the rhythm fields
# only, so no record to authorize.
class RhythmPreviewsController < ApplicationController
  def show
    form = TaskForm.new(params.fetch(:task, {}).permit(:recurrence_type, :due_on, :interval, :unit, weekdays: []))
    render partial: "tasks/rhythm_preview", locals: { form: }
  end
end
