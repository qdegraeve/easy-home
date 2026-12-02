# The words of the history (HistoryController) and of the passages of a task (its sheet): when it was done, by whom,
# and how a passage went.
module HistoryHelper
  # "Pétunia  d’eau" => "petunia d’eau": accents and case aside, spaces squeezed, nothing else changed. The same as
  # normalize() in history_search_controller.js, so that what is typed finds what is written.
  def self.searchable(text)
    text.unicode_normalize(:nfd).gsub(/\p{Mn}/, "").downcase.squish
  end

  # "Fait aujourd'hui", "Fait hier", "Fait lun 7" (this week), "Fait le 28 nov.".
  def done_when(occurrence)
    date = occurrence.completed_at.to_date
    days = (Time.zone.today - date).to_i
    return t("history.done.today") if days.zero?
    return t("history.done.yesterday") if days == 1
    return t("history.done.weekday", day: l(date, format: "%a %-d")) if days < 7

    t("history.done.date", date: l(date, format: "%-d %b"))
  end

  # "par toi", "par Sam", "par la pluie", "par un ancien membre" (account deleted), like a line of the agenda.
  def done_by(occurrence)
    return t("journal_entry_component.by_rain") if occurrence.by_rain?
    return t("journal_entry_component.by_former_member") unless occurrence.completed_by
    return t("journal_entry_component.by_you") if occurrence.completed_by == Current.user

    t("journal_entry_component.by", name: occurrence.completed_by.display_name)
  end

  # How a passage went: "à temps", "2 jours de retard", "Non fait", "Reporté".
  def passage_outcome(occurrence)
    return t("history.passage.missed") if occurrence.missed?
    return t("history.passage.postponed") if occurrence.postponed?

    late = days_late(occurrence)
    late.positive? ? t("history.passage.late", count: late) : t("history.passage.on_time")
  end

  # Days between the day due and the day done (in the household's zone): 0 on time or early.
  def days_late(occurrence)
    [ (occurrence.completed_at.to_date - occurrence.due_at.to_date).to_i, 0 ].max
  end

  # What a row is searched by, accents and case aside (history_search_controller.js does the same to the query): the
  # task, its subject and how to do it; a watering by "arrosage" and its plant.
  def history_search_text(task)
    words = task.watering? ? [ t("history.watering_words"), task.subject&.name ] : [ task.title, task.subject&.name ]
    words << task.instructions
    HistoryHelper.searchable(words.compact.join(" "))
  end
end
