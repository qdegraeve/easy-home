# What is late (UX review v3, decisions of December 1st), opened from the red badge of the agenda or of today's page:
# a modal in the Android app, a page in the browser, with Fait and Reporter, the waterings on one line. ?from=today:
# opened from today's page, which is the way back and its tab (Fait and Reporter come back to this same URL).
class AgendaLateController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :show?
    @from_today = params[:from] == "today"
    @current_tab = :today if @from_today
    @late = DueOccurrencesQuery.new(policy_scope(TaskOccurrence)).call(household_ids: @household.id)
      .where(due_at: ...Time.zone.today.beginning_of_day)
      .includes(task: { subject: :location }).order(:due_at, :id).to_a
  end
end
