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
    # What is due is done from today or what is late; a day ahead only says it is planned (it may have been done
    # early today: "Fait" again would be refused).
    ahead = @day > Time.zone.today
    @due = ahead ? [] : with_places(by_kind.fetch(:due, []).map(&:occurrence))
    @done = by_kind.fetch(:done, []).map(&:occurrence).sort_by { |occurrence| -occurrence.completed_at.to_i }
    @not_done = by_kind.values_at(:missed, :postponed).compact.flatten.map(&:occurrence)
    @planned = by_kind.values_at(*(ahead ? %i[due planned probable] : %i[planned probable])).compact.flatten
  rescue ArgumentError
    redirect_to agenda_path
  end

  private

  # The places of the plants to water ("Terrasse 2 · salon 1" on the watering line), loaded at once.
  def with_places(occurrences)
    plants = occurrences.map { |occurrence| occurrence.task.subject }.grep(Plant)
    ActiveRecord::Associations::Preloader.new(records: plants, associations: :location).call
    occurrences
  end
end
