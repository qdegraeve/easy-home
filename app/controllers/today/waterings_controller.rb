module Today
  # Detail of a watering line ("Arroser · 3", today or late): the plants of that line (?ids=), by location, all checked;
  # unchecking the ones not watered keeps the gesture quick for the usual case. Without ids, every watering due.
  class WateringsController < ApplicationController
    def show
      @household = current_household
      return redirect_to(today_path) unless @household

      authorize @household, :show?
      @occurrences = DueOccurrencesQuery.new(policy_scope(TaskOccurrence)).call(household_ids: @household.id)
        .merge(Task.where(template_key: Plant::WATERING_TEMPLATE_KEY))
        .includes(task: { subject: :location }).order(:due_at, :id)
      @occurrences = @occurrences.where(id: Array(params[:ids])) if params[:ids].present?
      @occurrences = @occurrences.to_a
      return redirect_to(today_path, notice: t(".nothing")) if @occurrences.empty?

      @by_location = @occurrences.group_by { |occurrence| occurrence.task.subject.location }
        .sort_by { |location, _| [ location ? 0 : 1, location&.name.to_s ] }
    end
  end
end
