# The days of the agenda (week, month: chips and a label) and the rows of what is planned on a day, from the entries of
# CalendarQuery. What is due is shown by TaskListComponent, what was done or missed by JournalEntryComponent.
module AgendaHelper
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
  # one missed: grey), :done (everything done), nil (nothing, or only postponed). Said in the label of the day.
  def past_day_mark(entries)
    return if entries.blank?
    return :late if entries.any? { |entry| entry.kind == :due || (entry.kind == :missed && entry.task.critical?) }
    return :missed if entries.any? { |entry| entry.kind == :missed }

    :done if entries.any? { |entry| entry.kind == :done }
  end

  # A chip of a day (week, month), Google Agenda style: what it is, read without opening the day.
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
    late: "bg-danger text-white",
    closed: "bg-subtle text-muted line-through"
  }.freeze
  CHIP_ORDER = %i[late due planned probable missed done].freeze

  # The chips of a day: late first, then what is due, planned, probable, then what was missed or done; the waterings of
  # the same kind on one chip ("Arroser 3"), or one chip a plant, named, where there is room (split_waterings: the
  # week on a computer). A postponement says nothing: its new date has its own chip.
  def day_chips(day, entries, split_waterings: false)
    today = Time.zone.today
    Array(entries).reject { |entry| entry.kind == :postponed }
      .group_by do |entry|
        kind = chip_kind(entry, day, today)
        entry.task.watering? && !split_waterings ? [ :watering, kind ] : [ entry, kind ]
      end
      .each_with_index.sort_by { |((_, kind), _), index| [ CHIP_ORDER.index(kind), index ] }.map(&:first)
      .map do |(_, kind), list|
        Chip.new(label: chip_label(list, split_waterings:), tone: chip_tone(kind, list.first.task))
      end
  end

  # "Arroser 3" for the waterings together, the plant's name where they are split, else the title.
  def chip_label(entries, split_waterings:)
    task = entries.first.task
    return task.title unless task.watering?
    return task.subject.name if split_waterings && task.subject

    t("agenda.chips.water", count: entries.size)
  end

  # The data of a link to a day or to what is late: in a dialog over the agenda on a computer
  # (modal_link_controller.js), a native modal in the Android app (path configuration). Never prefetched on hover: the
  # prefetch would load the whole page, then reused by the dialog.
  # inline_url: where the link leads on a computer instead of the dialog (a day of the week, in a panel over it).
  def modal_link_data(inline_url: nil)
    return {} if hotwire_native_app?

    { controller: "modal-link", action: "modal-link#route", turbo_prefetch: false,
      modal_link_inline_url_value: inline_url }.compact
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
