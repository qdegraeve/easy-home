# The marks of the days (week strip, month grid) and the rows of what is planned on a day, from the entries of
# CalendarQuery. What is due is shown by TaskListComponent, what was done or missed by JournalEntryComponent.
module AgendaHelper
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

  # Row of what is planned on a day: one task, or the waterings of several plants of the same kind together.
  PlannedRow = Data.define(:kind, :entries) do
    def task
      entries.first.task
    end

    def waterings?
      task.watering? && entries.many?
    end
  end

  # The mark of a past day: :late (still to do, or a task that must not be missed, missed: red), :missed (a flexible
  # one missed: grey), :done (everything done), nil (nothing, or only postponed). Today and the days ahead have dots.
  def past_day_mark(entries)
    return if entries.blank?
    return :late if entries.any? { |entry| entry.kind == :due || (entry.kind == :missed && entry.task.critical?) }
    return :missed if entries.any? { |entry| entry.kind == :missed }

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

  # For screen readers: "samedi 12 décembre, 3 choses prévues", "jeudi 3 décembre, en retard ou non fait…".
  def day_label(day, entries, mark)
    coming = Array(entries).count { |entry| !entry.kind.in?(CLOSED) }
    summary = if day < Time.zone.today
      t("agenda.day.mark.#{mark}") if mark
    elsif coming.positive?
      t("agenda.day.coming", count: coming)
    end
    [ l(day, format: "%A %-d %B"), summary ].compact.join(", ")
  end

  # The rows of what is planned (certain or probable): the waterings of several plants on one line.
  def planned_rows(entries)
    entries
      .group_by { |entry| entry.task.watering? ? [ :watering, entry.kind ] : entry }
      .map { |_, list| PlannedRow.new(kind: list.first.kind, entries: list) }
  end

  def planned_row_title(row)
    return row.task.title unless row.task.watering?
    return t("agenda.rows.water", name: row.task.subject.name) unless row.waterings?

    t("agenda.rows.water_many", count: row.entries.size)
  end

  # Where a row leads: the sheet of its task, the list of the plants for several waterings.
  def planned_row_path(row)
    row.waterings? ? plants_path : task_path(row.task)
  end

  # "Piscine · Chaque semaine, le samedi", "Prévu si fait à temps", "Prévu si fait à temps · Basilic et Ficus".
  def planned_row_detail(row)
    if row.waterings?
      [ t("agenda.rows.probable"), names_sentence(row.entries.map { |entry| entry.task.subject.name }) ].join(" · ")
    elsif row.kind == :probable
      t("agenda.rows.probable")
    else
      [ (row.task.subject.name unless row.task.watering? || row.task.subject.nil?), rhythm_label(row.task) ]
        .compact.join(" · ")
    end
  end

  # "aujourd'hui", "demain", "dans 2 jours", "hier", "il y a 7 jours".
  def relative_day(day)
    days = (day - Time.zone.today).to_i
    key = { 0 => "today", 1 => "tomorrow", -1 => "yesterday" }.fetch(days) { days.positive? ? "ahead" : "ago" }
    t("agenda.relative.#{key}", count: days.abs)
  end
end
