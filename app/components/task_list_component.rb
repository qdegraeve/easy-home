# The open occurrences of a list (home page), one row per gesture rather than per object (UX review): all the
# waterings of the list on a single line, "Arroser · 4", done in one tap or detailed by location; the other tasks one
# row each. A single watering keeps its own row, with the plant's name. The tasks that must not be missed come first.
class TaskListComponent < ApplicationComponent
  # The rows shown, for the count in the title: several waterings make one.
  def self.row_count(occurrences)
    waterings = occurrences.count { |occurrence| occurrence.task.watering? }
    occurrences.size - waterings + [ waterings, 1 ].min
  end

  def initialize(occurrences:, title:, id:, empty: nil)
    @title = title
    @id = id
    @empty = empty
    waterings, @others = occurrences.partition { |occurrence| occurrence.task.watering? }
    @waterings = waterings.size > 1 ? waterings : []
    @others = waterings + @others if waterings.size == 1
    @critical, @others = @others.partition { |occurrence| occurrence.task.critical? }
    TaskOccurrence.preload_last_closed_at(occurrences.reject(&:last_closed_at_loaded?))
  end

  private

  attr_reader :critical, :waterings, :others, :title, :id, :empty

  # The gesture first (UX review, "une ligne par geste"): "Traiter au savon noir" over "Citronnier". A watering keeps
  # the plant as its title, the drop says the gesture, and leads to the plant; any other task opens its sheet (what
  # to do and how).
  def row(occurrence)
    task = occurrence.task
    TaskRowComponent.new(
      occurrence:,
      title: task.watering? ? task.subject.name : task.title,
      href: task.watering? ? helpers.polymorphic_path(task.subject) : helpers.task_path(task),
      detail: row_detail(occurrence),
      postpone: true
    )
  end

  # The plant or equipment; for a task of the house due today, the time of its reminder ("ce soir 19 h"), if any (a
  # late one is no longer reminded).
  # "Arroser tout": not for a read-only guest (ADR 0024).
  def can_water_all?
    helpers.can_do_tasks?(waterings.first.task.household_id)
  end

  def row_detail(occurrence)
    task = occurrence.task
    return t(".watering") if task.watering?
    return task.subject.name if task.subject

    ReminderTime.label(task.reminder_minute) if task.reminder_minute && occurrence.due_at.to_date == Time.zone.today
  end

  # The page of the list ("Tout arroser" and the detail of the waterings come back to it): in the dialog over the
  # agenda (a frame request), the agenda behind it.
  def return_to
    helpers.page_behind_dialog(helpers.request.fullpath)
  end

  # "Terrasse : 3 · Salon : 1": where the plants to water are, by location (plants without location last). The count
  # apart, so that it never reads as the name of a room ("Salon 2").
  def watering_places
    counts = waterings.map { |occurrence| occurrence.task.subject.location&.name }.tally
    counts.sort_by { |name, _| [ name ? 0 : 1, name.to_s ] }.map do |name, count|
      t(".place", place: name || t(".no_location"), count:)
    end.join(" · ").upcase_first
  end
end
