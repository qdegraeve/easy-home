# A task done when needed (Recurrence::OnDemand) in a list: what to do and when it was last done ("dernière fois :
# sam 14 nov.", "jamais fait"), opening its sheet, with a "Fait" button that records it (Tasks::RecordDone); once done
# today, a calm "done today" instead. Under "Quand il le faut" in "Aujourd'hui", never due: it has no date. tile:
# false in the sheet of its plant or equipment.
#
#   render OnDemandTaskRowComponent.new(task:, last_done_at: nil)
class OnDemandTaskRowComponent < ApplicationComponent
  def initialize(task:, last_done_at:, tile: true)
    @task = task
    @last_done_at = last_done_at
    @tile = tile
  end

  private

  attr_reader :task, :last_done_at, :tile

  def done_today?
    last_done_at&.to_date == Time.zone.today
  end

  # Not for a read-only guest (ADR 0024).
  def can_do?
    helpers.can_do_tasks?(task.household_id)
  end

  # "Marquer comme fait : Remettre du sel (Lave-vaisselle)", like the other rows.
  def done_label
    return t("task_row_component.done", title: task.title) unless task.subject

    t("task_row_component.done_with_subject", title: task.title, subject: task.subject.name)
  end

  def last_done_label
    return t(".never") unless last_done_at

    t(".last_done", date: l(last_done_at.to_date, format: :day))
  end
end
