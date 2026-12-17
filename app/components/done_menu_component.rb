# The menu beside a "Fait" ("I did it, but forgot to say so"): "Fait hier", recorded at once, and "Un autre jour…",
# the day chosen in the dialog over the page. A small arrow opens it, a native popover: closed by a tap outside or
# Escape, under its arrow where the browser can place it (anchor positioning), else in the middle of the screen.
# Nothing when no other day is possible (days: those of TaskOccurrence#done_on_days), "Fait hier" only when yesterday
# is one of them. The day is checked again on the server (Tasks::Complete, Tasks::RecordDone).
#
#   render DoneMenuComponent.new(
#     id: dom_id(occurrence, :done_menu), what: "Tailler · Citronnier", days: occurrence.done_on_days,
#     url: task_occurrence_completion_path(occurrence), other_day_url: new_task_occurrence_completion_path(occurrence)
#   )
class DoneMenuComponent < ApplicationComponent
  # params: what the "Fait hier" form carries besides (from the sheet, the waterings of a line and where to go back).
  # yesterday: false when yesterday is not possible although within the days (a task done when needed, done then).
  def initialize(id:, what:, days:, url:, other_day_url:, params: {}, yesterday: true)
    @id = id
    @what = what
    @days = days
    @url = url
    @other_day_url = other_day_url
    @params = params
    @yesterday = yesterday
  end

  def render?
    days.begin < Time.zone.today
  end

  private

  attr_reader :id, :what, :days, :url, :other_day_url, :params

  def yesterday?
    @yesterday && days.cover?(Time.zone.yesterday)
  end

  def yesterday_params
    params.merge(done_on: Time.zone.yesterday.iso8601)
  end

  def anchor
    "--#{id}"
  end

  def item_class
    "flex min-h-12 w-full items-center gap-2 px-4 text-left font-extrabold whitespace-nowrap hover:bg-subtle"
  end
end
