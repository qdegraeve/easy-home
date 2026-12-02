# "Historique" (UX review v3, "Organisation en trois onglets"): one line per task, the most recently done first, with
# who did it and whether it is often late, and a search over the tasks, their subject and how to do them (in the
# browser: the page holds every task). It replaces the journal, a feed of 60 days: what happened on a day is in its
# modal (AgendaDaysController), the passages of a task in its sheet.
class HistoryController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :show?
    # A guest with nothing to see is told why, as on today's page (ADR 0019).
    @guest = @household.members.guest.find_by(user: Current.user)
    @items = TaskHistoryQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
      .call(household_ids: @household.id)
  end
end
