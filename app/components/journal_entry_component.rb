# One line of the journal (UX review, "qui a fait quoi"): what changes from a line to the next first (the plant
# watered, the task done), then what happened, who did it and when. A completion can be undone from here; a postponed
# or missed occurrence is a discreet line, nothing to undo, but a miss still to catch up can be noted done (Je l'ai
# fait). The line leads to the task sheet (the plant for a watering). Used by the journal and by the agenda (today,
# yesterday), where the avatar of who did it comes before (UX review v3, "on y voit les gens"). tile: false in the sheet
# of an equipment, whose tile it would repeat.
#
#   render JournalEntryComponent.new(entry: occurrence, user: Current.user)
#   => Basilic / Arrosé · par Sam · 18 h 00   [Annuler]
class JournalEntryComponent < ApplicationComponent
  def initialize(entry:, user:, avatar: false, tile: true)
    @entry = entry
    @task = entry.task
    @user = user
    @avatar = avatar
    @tile = tile
  end

  private

  attr_reader :entry, :task, :user, :tile

  # The line leads where its open rows lead (TaskListComponent): the plant for a watering, else the task sheet. Its
  # entries come from policy_scope: a guest only sees those of the tasks opened to them, whose sheet they may open.
  def href
    task.watering? && task.subject ? helpers.polymorphic_path(task.subject) : helpers.task_path(task)
  end

  # The person who did it, a member still there.
  # "Annuler" a completion: not for a read-only guest (ADR 0024).
  def cancel?
    entry.done? && helpers.can_do_tasks?(task.household_id)
  end

  # "Je l'ai fait" on a miss still to catch up (Task#catchable?): done on its day, the bins taken out but not noted.
  def catch_up?
    entry.missed? && helpers.can_do_tasks?(task.household_id) && task.catchable?(entry)
  end

  def avatar_of
    entry.completed_by if @avatar && entry.done? && !entry.by_rain?
  end

  def title
    task.watering? ? task.subject&.name || task.title : task.title
  end

  # "Arrosé · par Sam · 18 h 00", "Citronnier · Échéance reportée · par toi", "Non fait, prévu le lun 16 nov.".
  def meta
    parts = [ (task.subject.name if task.subject && !task.watering?) ]
    if entry.missed?
      parts << t(task.watering? ? ".watering_missed" : ".missed", date: l(entry.due_at.to_date, format: :day))
    elsif entry.postponed?
      parts += [ t(task.watering? ? ".watering_postponed" : ".postponed"), author ]
    else
      parts += [ (t(".watered") if task.watering? && !entry.by_rain?), author, l(entry.completed_at, format: :hour) ]
    end
    parts.compact.join(" · ")
  end

  # "par toi", "par Sam", "par la pluie", "par un ancien membre" (account deleted, ADR 0019) (User#display_name).
  def author
    return t(entry.done? && task.watering? ? ".watered_by_rain" : ".by_rain") if entry.by_rain?
    return t(".by_former_member") unless entry.completed_by
    return t(".by_you") if entry.completed_by == user

    t(".by", name: entry.completed_by.display_name)
  end

  # "Arrosage · Basilic", "Tailler · Citronnier": names the line in the cancel button and its confirmation.
  def what
    return t(".what_watering", name: task.subject.name) if task.watering? && task.subject

    task.subject ? t(".what_task", title: task.title, name: task.subject.name) : task.title
  end

  # Nothing is rescheduled for a stopped task (an archived plant): the confirmation does not promise it.
  def confirm_message
    t(task.active? ? ".cancel_confirm" : ".cancel_confirm_stopped", what:, date: date_label)
  end

  def date_label
    l(entry.completed_at.to_date, format: :day)
  end
end
