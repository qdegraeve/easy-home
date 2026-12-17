# One open task in a list (UX review, "Ligne de tâche"): domain mark, what to do, when it is due, and a round "done"
# button of 44 px, empty until pressed (an action, not a state). Once done today, the button gives way to a calm
# "done today" label; a task done on its day has none before the evening before (TaskOccurrence#completable?). With
# postpone, a due or late task also offers a "Reporter" pill (Tasks::Postpone), rather than staying late. A
# read-only guest gets neither (ADR 0024). tile: false in the sheet of its plant or equipment, whose tile it would
# repeat.
#
#   render TaskRowComponent.new(occurrence:, title: "Citronnier", href: plant_path(plant), detail: "Arrosage")
#   => Citronnier / Arrosage · demain
class TaskRowComponent < ApplicationComponent
  renders_one :actions

  def initialize(occurrence:, title:, detail: nil, href: nil, done_today: false, postpone: false, tile: true)
    @occurrence = occurrence
    @task = occurrence.task
    @title = title
    @detail = detail
    @href = href
    @done_today = done_today
    @postpone = postpone
    @tile = tile
  end

  private

  attr_reader :occurrence, :task, :title, :detail, :href, :done_today, :tile

  def postpone?
    @postpone && !done_today && occurrence.due_by? && can_do?
  end

  def can_do?
    helpers.can_do_tasks?(task.household_id)
  end

  # "Reporter à demain : Tailler (Citronnier)".
  def postpone_label
    return t(".postpone", title: task.title) unless task.subject

    t(".postpone_with_subject", title: task.title, subject: task.subject.name)
  end

  # Button name for screen readers, an action: "J'ai arrosé : Citronnier", "Marquer comme fait : Tailler
  # (Citronnier)".
  def done_label
    return t(".done_watering", name: task.subject.name) if task.watering?
    return t(".done_with_subject", title: task.title, subject: task.subject.name) if task.subject

    t(".done", title: task.title)
  end

  def done_today_label
    task.watering? ? t(".watered_today") : t(".done_today")
  end
end
