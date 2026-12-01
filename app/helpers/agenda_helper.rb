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

  # A chip of the month grid, Google Agenda style: what it is, read without opening the day.
  Chip = Data.define(:label, :tone)
  # The look of a chip by what it says (written in full for Tailwind): to do in the colour of its domain, probable in a
  # dashed outline, late or a critical one missed in red, done or missed greyed.
  CHIP_TONES = {
    plants: "bg-plants-soft text-plants",
    house: "bg-waste-soft text-waste",
    pool: "bg-pool-soft text-pool",
    pets: "bg-pets-soft text-pets",
    gear: "bg-gear-soft text-gear",
    probable: "border border-dashed border-field text-muted",
    late: "bg-alert text-white",
    closed: "bg-subtle text-muted line-through"
  }.freeze
  CHIP_ORDER = %i[late due planned probable missed done].freeze

  # The chips of a day: late first, then what is due, planned, probable, then what was missed or done; the waterings of
  # the same kind on one chip ("Arroser 3"). A postponement says nothing: its new date has its own chip.
  def day_chips(day, entries)
    today = Time.zone.today
    Array(entries).reject { |entry| entry.kind == :postponed }
      .group_by do |entry|
        kind = chip_kind(entry, day, today)
        entry.task.watering? ? [ :watering, kind ] : [ entry, kind ]
      end
      .each_with_index.sort_by { |((_, kind), _), index| [ CHIP_ORDER.index(kind), index ] }.map(&:first)
      .map do |(_, kind), list|
        task = list.first.task
        label = task.watering? ? t("agenda.chips.water", count: list.size) : task.title
        Chip.new(label:, tone: chip_tone(kind, task))
      end
  end

  # The data of a link to a day or to what is late: in a dialog over the agenda on a computer
  # (modal_link_controller.js), a native modal in the Android app (path configuration). Never prefetched on hover: the
  # prefetch would load the whole page, then reused by the dialog.
  def modal_link_data
    return {} if hotwire_native_app?

    { controller: "modal-link", action: "modal-link#route", turbo_prefetch: false }
  end

  # The content of a day or of what is late: in the frame of the dialog when loaded there (everything in it targets the
  # page), as is on a page of its own (no second "modal" frame beside the one of the layout).
  def modal_frame(&)
    turbo_frame_request? ? turbo_frame_tag("modal", target: "_top", &) : capture(&)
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

  def chip_kind(entry, day, today)
    return :late if entry.kind == :due && day < today
    return :late if entry.kind == :missed && entry.task.critical?

    entry.kind
  end

  def chip_tone(kind, task)
    case kind
    when :late then CHIP_TONES[:late]
    when :probable then CHIP_TONES[:probable]
    when :done, :missed then CHIP_TONES[:closed]
    else CHIP_TONES.fetch(task_domain(task), CHIP_TONES[:house])
    end
  end

  # "aujourd'hui", "demain", "dans 2 jours", "hier", "il y a 7 jours".
  def relative_day(day)
    days = (day - Time.zone.today).to_i
    key = { 0 => "today", 1 => "tomorrow", -1 => "yesterday" }.fetch(days) { days.positive? ? "ahead" : "ago" }
    t("agenda.relative.#{key}", count: days.abs)
  end
end
