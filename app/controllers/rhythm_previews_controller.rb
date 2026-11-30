# The next dates of the rhythm as typed in the task form (UX review v3, "aperçu des trois prochaines dates"): the
# engine computes them on the server, no date logic in JavaScript. From the rhythm fields only; editing a task
# (task_id, through policy_scope), from what it keeps when its date does not change (Tasks::Update).
class RhythmPreviewsController < ApplicationController
  FIELDS = [ :recurrence_type, :due_on, :interval, :unit, :critical, { weekdays: [] } ].freeze

  def show
    form = TaskForm.new(params.permit(task: FIELDS).fetch(:task, {}))
    task = policy_scope(Task).find_by(id: params[:task_id]) if params[:task_id].present?
    render partial: "tasks/rhythm_preview", locals: { form:, task: }
  end
end
