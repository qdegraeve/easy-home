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

  # A chip of a day (week, month), Google Agenda style: what it is, read without opening the day. In the ink of its
  # domain, and the state of a Ui::TagComponent.
  Chip = Data.define(:label, :ink, :state)
  CHIP_STATES = {
    late: :late,
    due: :planned,
    planned: :planned,
    probable: :probable,
    missed: :done,
    done: :done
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
        task = list.first.task
        Chip.new(label: chip_label(list, split_waterings:), ink: task_ink(task), state: CHIP_STATES.fetch(kind))
      end
  end

  # "Arroser 3" for the waterings together, the plant's name where they are split, else the title.
  def chip_label(entries, split_waterings:)
    task = entries.first.task
    return task.title unless task.watering?
    return task.subject.name if split_waterings && task.subject

    t("agenda.chips.water", count: entries.size)
  end

  # The data of a link to a day, to what is late or to a detail of a sheet (an analysis): in the dialog over the page
  # (shared/_modal), which neither moves nor reloads, in the Android app too (a sheet risen over the page, rather than
  # a screen of its own). Never prefetched on hover: the prefetch would load the whole page, then reused by the dialog.
  def modal_link_data
    { turbo_frame: "modal", turbo_prefetch: false }
  end

  # The content of a day, of what is late or of a detail: in the frame of the dialog when loaded there (everything in
  # it targets the page), as is on a page of its own (no second "modal" frame beside the one of the layout). In the
  # dialog, the message of an action that stayed in it ("Espèce enregistrée"), which the toasts of the page never get.
  def modal_frame(&)
    return capture(&) unless turbo_frame_request?

    turbo_frame_tag("modal", target: "_top") do
      messages = [ [ flash[:notice], "status" ], [ flash[:alert], "alert" ] ].filter_map do |message, role|
        tag.p(message, role:, class: "mb-4 border-2 border-line bg-sheet px-4 py-3 font-extrabold") if message
      end
      safe_join([ *messages, capture(&) ])
    end
  end

  # The data of a form whose answer stays in the dialog (accepting a proposal of an analysis, asking a question), the
  # page behind refreshed once it is closed (modal_controller.js); on a page of its own, a form as any other. A form
  # of the page with it opens the dialog on its answer.
  def modal_stay_data
    turbo_frame_request? ? { turbo_frame: "modal" } : {}
  end

  # "Samedi 12 décembre".
  def day_title(date)
    l(date, format: "%A %-d %B").upcase_first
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

  # "aujourd'hui", "demain", "dans 2 jours", "hier", "il y a 7 jours".
  def relative_day(day)
    days = (day - Time.zone.today).to_i
    key = { 0 => "today", 1 => "tomorrow", -1 => "yesterday" }.fetch(days) { days.positive? ? "ahead" : "ago" }
    t("agenda.relative.#{key}", count: days.abs)
  end
end
