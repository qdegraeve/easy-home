# What is late (UX review v3, decisions of December 1st), opened from the red badge of the agenda: a modal in the
# Android app, a page in the browser, with Fait and Reporter, the waterings on one line. Today's page lists it itself.
class AgendaLateController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :show?
    @late = DueOccurrencesQuery.new(policy_scope(TaskOccurrence)).call(household_ids: @household.id)
      .where(due_at: ...Time.zone.today.beginning_of_day)
      .includes(task: { subject: [ :location, Photo::FACE_INCLUDES ] }).order(:due_at, :id).to_a
  end
end
