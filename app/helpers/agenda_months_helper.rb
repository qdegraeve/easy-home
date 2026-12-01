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

  # Row of the detail of a day: one task, or the waterings of the same kind (and by the same person) together.
  DayRow = Data.define(:kind, :entries) do
    def task
      entries.first.task
    end
    def occurrence
      entries.first.occurrence
    end
  end

  # The mark of a past day: :missed_critical (a task that must not be missed, missed), :missed (something missed or
  # still late), :done (everything done), nil (nothing). Today and the days ahead have dots instead.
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

  # For screen readers: "samedi 12 décembre 2026, 3 choses prévues", "jeudi 3 décembre 2026, non fait".
  def day_label(day, entries, mark)
    coming = Array(entries).count { |entry| !entry.kind.in?(CLOSED) }
    summary = if day < Time.zone.today
      t("agenda_months.day.mark.#{mark}") if mark
    elsif coming.positive?
      t("agenda_months.day.coming", count: coming)
    end
    [ l(day, format: :long), summary ].compact.join(", ")
  end

  # The rows of the detail of a day: the waterings of several plants on one line, the rest one per task.
  def day_rows(entries)
    entries
      .group_by { |entry| entry.task.watering? ? [ :watering, entry.kind, entry.occurrence&.completed_by ] : entry }
      .map { |_, list| DayRow.new(kind: list.first.kind, entries: list) }
  end

  def day_row_title(row)
    return row.task.title unless row.task.watering?
    return t("agenda_months.show.water", name: row.task.subject.name) if row.entries.one?

    t("agenda_months.show.water_many", count: row.entries.size)
  end

  # "Piscine · chaque samedi", "par Léa à 18 h 10", "Non fait · à ne pas rater", "prévu si fait à temps"…
  def day_row_detail(row, day)
    case row.kind
    when :done then done_detail(row.occurrence)
    when :missed then t("agenda_months.show.missed#{'_critical' if row.task.critical?}")
    when :postponed then t("agenda_months.show.postponed")
    when :probable then t("agenda_months.show.probable")
    else
      return t("agenda_months.show.late") if row.kind == :due && day < Time.zone.today

      [ (row.task.subject.name unless row.task.watering? || row.task.subject.nil?), rhythm_label(row.task) ]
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

  def done_detail(occurrence)
    return t("agenda_months.show.by_rain") if occurrence.by_rain?

    time = l(occurrence.completed_at, format: :hour)
    return t("agenda_months.show.done_at", time:) unless occurrence.completed_by

    t("agenda_months.show.done_by", name: occurrence.completed_by.display_name, time:)
  end
end
