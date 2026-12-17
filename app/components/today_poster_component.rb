# The poster of what to do today (TodayItem): what, since when, and "C'est fait", for the wall and Aujourd'hui. Its ink
# is that of Aujourd'hui, wherever it is; its drawing comes from its text: the same task always has the same poster.
class TodayPosterComponent < ApplicationComponent
  # Beyond, the pips tell nothing and would leave the poster.
  MAX_PIPS = 8

  # details: also "Reporter" and "Détails", for Aujourd'hui. index, count: its place among the posters. attributes:
  # those of the section (its place on the wall).
  def initialize(item:, can_do:, href: nil, label: nil, details: false, index: 0, count: 1, **attributes)
    @item = item
    @can_do = can_do
    @href = href
    @label = label
    @details = details
    @index = index
    @count = count
    @attributes = attributes
  end

  private

  attr_reader :item, :can_do, :href, :label, :details, :index, :count, :attributes

  def title
    return item.task.title unless item.waterings?
    return t(".water", name: item.task.subject.name) if item.occurrences.one?

    t(".water_many", count: item.occurrences.size)
  end

  def ink
    Section.find(:today).ink
  end

  # The size of the title, in hundredths of its box: its longest word fits the width, the whole text the height.
  def title_style
    length = Math.sqrt(title.length)
    longest = title.split.map(&:length).max
    "font-size: min(#{(114 / length).round}cqw, #{(150 / length).round}cqh, #{(165.0 / longest).round}cqw)"
  end

  def done_url
    return helpers.task_occurrence_completion_path(item.occurrence) if item.occurrences.one?

    helpers.task_occurrences_batch_completion_path
  end

  def done_params
    return {} if item.occurrences.one?

    { occurrence_ids: item.occurrences.map(&:id), return_to: helpers.request.fullpath }
  end

  # "Fait hier", "Un autre jour…" beside "C'est fait" (DoneMenuComponent).
  def done_menu
    return helpers.occurrence_done_menu(item.occurrence, place: :poster) if item.occurrences.one?

    helpers.waterings_done_menu(item.occurrences, place: "poster_#{item.key}", return_to: helpers.request.fullpath)
  end

  def details_url
    return helpers.today_watering_path(ids: item.occurrences.map(&:id)) if item.occurrences.many?

    item.waterings? ? helpers.polymorphic_path(item.task.subject) : helpers.task_path(item.task)
  end
end
