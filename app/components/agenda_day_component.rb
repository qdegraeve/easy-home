# A day of the agenda, week or month: its number, then what there is, to read without opening it, then "+N". Where there
# is no room (the month on a phone), a dot for each thing.
#
#   render AgendaDayComponent.new(day:, entries: @days[day], href: …, view: :week, data: …, selected: true)
#
# view: :week (its weekday written, more chips, one a plant on a computer) or :month. muted: out of the month shown.
# selected: the day shown apart, in the panel of a computer or under the month of a phone.
class AgendaDayComponent < ApplicationComponent
  # How many chips before "+N", on a phone and on a computer.
  CHIPS = { week: [ 4, 6 ], month: [ 4, 3 ] }.freeze

  def initialize(day:, entries:, view:, href:, data: {}, muted: false, selected: false)
    @day = day
    @entries = entries
    @view = view
    @href = href
    @data = data
    @muted = muted
    @selected = selected
    @phone_limit, @computer_limit = CHIPS.fetch(view)
  end

  private

  attr_reader :day, :entries, :view, :href, :data, :muted, :selected, :phone_limit, :computer_limit

  def week?
    view == :week
  end

  def today?
    day == Time.zone.today
  end

  def past?
    day < Time.zone.today
  end

  def number
    week? ? l(day, format: "%a %-d") : day.day.to_s
  end

  def label
    helpers.day_label(day, entries, (helpers.past_day_mark(entries) if past?))
  end

  def phone_chips
    @phone_chips ||= helpers.day_chips(day, entries)
  end

  def computer_chips
    @computer_chips ||= week? ? helpers.day_chips(day, entries, split_waterings: true) : phone_chips
  end

  def css_class
    class_names(
      "flex h-full flex-col border-2 border-ink text-left hover:bg-subtle active:bg-subtle",
      "min-h-29 gap-1 p-1.5 md:min-h-64 md:p-2": week?,
      "min-h-14 items-center gap-1 p-1 md:min-h-28 md:items-stretch": !week?,
      "bg-subtle": muted || (week? && past?),
      # In the panel of a computer for a day of the week, under the month on a phone.
      "md:ring-4 md:ring-inset md:ring-(--ink-background)": selected && week?,
      "max-md:ring-4 max-md:ring-inset max-md:ring-(--ink-background)": selected && !week?
    )
  end
end
