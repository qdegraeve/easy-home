# The marks and rows of the month view (AgendaMonthsController), from the entries of CalendarQuery.
module AgendaMonthsHelper
  # A dot per domain: full for a date due or certain, an outline for a probable one (written in full for Tailwind).
  DOTS = {
    plants: [ "bg-plants", "border border-plants" ],
    house: [ "bg-waste", "border border-waste" ],
    pool: [ "bg-pool", "border border-pool" ],
    pets: [ "bg-pets", "border border-pets" ],
    gear: [ "bg-gear", "border border-gear" ]
  }.freeze
  MAX_DOTS = 3
  CLOSED = %i[done missed postponed].freeze

  # Row of the detail of a day: one task, or the waterings of several plants of the same kind (and done by the same
  # person, or by the rain) together.
  DayRow = Data.define(:kind, :entries) do
    def task
      entries.first.task
    end

    def occurrence
      entries.first.occurrence
    end

    def waterings?
      task.watering? && entries.many?
    end
  end

  # The mark of a past day: :missed_critical (a task that must not be missed, missed), :missed (something missed or
  # still late), :done (everything done), nil (nothing, or only postponed). Today and the days ahead have dots.
  def past_day_mark(entries)
    return if entries.blank?
    return :missed_critical if entries.any? { |entry| entry.kind == :missed && entry.task.critical? }
    return :missed if entries.any? { |entry| entry.kind.in?(%i[missed due]) }

    :done if entries.any? { |entry| entry.kind == :done }
  end

  # The dots of a day to come (or today): one per domain of what is due or planned, the first MAX_DOTS, and how many
  # more. Outline when all the dates of that domain are probable.
  def day_dots(entries)
    coming = Array(entries).reject { |entry| entry.kind.in?(CLOSED) }
    by_domain = coming.group_by { |entry| task_domain(entry.task) }.select { |domain, _| DOTS.key?(domain) }
    dots = by_domain.map do |domain, list|
      DOTS.fetch(domain)[list.all? { |entry| entry.kind == :probable } ? 1 : 0]
    end
    [ dots.first(MAX_DOTS), [ dots.size - MAX_DOTS, 0 ].max ]
  end

  # For screen readers: "samedi 12 décembre, 3 choses prévues, affiché", "jeudi 3 décembre, non fait".
  def day_label(day, entries, mark, selected:)
    coming = Array(entries).count { |entry| !entry.kind.in?(CLOSED) }
    summary = if day < Time.zone.today
      t("agenda_months.day.mark.#{mark}") if mark
    elsif coming.positive?
      t("agenda_months.day.coming", count: coming)
    end
    [ l(day, format: "%A %-d %B"), summary, (t("agenda_months.day.selected") if selected) ].compact.join(", ")
  end

  # The rows of the detail of a day: the waterings of several plants on one line, the rest one per task.
  def day_rows(entries)
    entries
      .group_by do |entry|
        next entry unless entry.task.watering?

        occurrence = entry.occurrence
        [ :watering, entry.kind, occurrence&.by_rain?, occurrence&.completed_by_id ]
      end
      .map { |_, list| DayRow.new(kind: list.first.kind, entries: list) }
  end

  def day_row_title(row)
    return row.task.title unless row.task.watering?
    return t("agenda_months.show.water", name: row.task.subject.name) unless row.waterings?

    t("agenda_months.show.water_many", count: row.entries.size)
  end

  # Where a row leads: the sheet of its task, the list of the plants for several waterings.
  def day_row_path(row)
    row.waterings? ? plants_path : task_path(row.task)
  end

  # "Piscine · chaque samedi", "par Léa à 18 h 10", "Non fait · à ne pas rater", "prévu si fait à temps"; for
  # several waterings, the plants ("Basilic, Ficus et Menthe") after who did them.
  def day_row_detail(row, day)
    status = status_detail(row, day)
    if row.waterings?
      [ status, names_sentence(row.entries.map { |entry| entry.task.subject.name }) ].compact.join(" · ")
    else
      status || [ (row.task.subject.name unless row.task.watering? || row.task.subject.nil?), rhythm_label(row.task) ]
        .compact.join(" · ")
    end
  end

  # "aujourd'hui", "demain", "dans 2 jours", "hier", "il y a 7 jours".
  def relative_day(day)
    days = (day - Time.zone.today).to_i
    key = { 0 => "today", 1 => "tomorrow", -1 => "yesterday" }.fetch(days) { days.positive? ? "ahead" : "ago" }
    t("agenda_months.show.relative.#{key}", count: days.abs)
  end

  private

  # What became of it, nil for a date due ahead or planned (its rhythm says more).
  def status_detail(row, day)
    case row.kind
    when :done then done_detail(row.occurrence, time: !row.waterings?)
    when :missed then t("agenda_months.show.missed#{'_critical' if row.task.critical?}")
    when :postponed then t("agenda_months.show.postponed")
    when :probable then t("agenda_months.show.probable")
    when :due then (t("agenda_months.show.late") if day < Time.zone.today)
    end
  end

  # "par Léa à 18 h 10", "par Léa" (several waterings, at several times), "arrosé par la pluie", "fait à 18 h 10".
  def done_detail(occurrence, time:)
    return t("agenda_months.show.by_rain") if occurrence.by_rain?

    name = occurrence.completed_by&.display_name
    at = l(occurrence.completed_at, format: :hour)
    key = [ ("by" if name), ("at" if time) ].compact.join("_").presence || "plain"
    t("agenda_months.show.done.#{key}", name:, time: at)
  end
end
