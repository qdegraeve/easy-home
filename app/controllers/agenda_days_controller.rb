# A day of the agenda (UX review v3, decisions of December 1st), touched in the week strip or the month grid: a modal
# in the Android app, a page in the browser. What is due (Fait, Reporter), what was done (by whom, Annuler), missed or
# postponed, then what is planned or probable.
class AgendaDaysController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :show?
    @day = Date.iso8601(params[:date])
    entries = CalendarQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
      .call(household_ids: @household.id, from: @day, to: @day).fetch(@day, [])
    by_kind = entries.group_by(&:kind)
    @due = by_kind.fetch(:due, []).map(&:occurrence)
    # Done first (most recent first), then missed and postponed: what happened on that day.
    @closed = by_kind.values_at(:done, :missed, :postponed).compact.flatten.map(&:occurrence)
      .sort_by { |occurrence| [ occurrence.done? ? 0 : 1, -occurrence.completed_at.to_i ] }
    @planned = by_kind.values_at(:planned, :probable).compact.flatten
  rescue Date::Error
    redirect_to root_path
  end
end
