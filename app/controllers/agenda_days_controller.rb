# A day of the agenda (UX review v3, decisions of December 1st), touched in the week or the month grid: a modal
# in the Android app, a dialog over the month on a computer, a page in the browser (AgendaDayQuery). On a computer the
# week shows its days in a panel over itself instead (AgendaWeeksController).
class AgendaDaysController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :show?
    @day = AgendaDayQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
      .call(household_ids: @household.id, day: Date.iso8601(params[:date]))
  rescue ArgumentError
    redirect_to agenda_path
  end
end
