# The agenda, week view (UX review v3, "Organisation en trois onglets"): the 7 days of a week as a grid of chips like
# the month (2 days a row on a phone, 7 columns on a computer), each day opening itself (AgendaDaysController), and
# the red badge of what is late (AgendaLateController). ?week=2026-12-07 shows the week of that day. Today's list is
# not here: it is the page of its own (HomeController).
class AgendaWeeksController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :show?
    today = Time.zone.today
    monday = week_param || today.beginning_of_week
    @week = monday..monday.end_of_week
    @days = CalendarQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
      .call(household_ids: @household.id, from: @week.first, to: @week.last, today:)
    @late_count = DueOccurrencesQuery.new(policy_scope(TaskOccurrence)).call(household_ids: @household.id)
      .where(due_at: ...today.beginning_of_day).count
  end

  private

  # The Monday of the week of "2026-12-09", within a sane range; anything else is the current week.
  def week_param
    date_param(:week)&.beginning_of_week
  end

  def date_param(name)
    day = Date.iso8601(params[name].to_s)
    day if day.year.between?(2000, 2100)
  rescue ArgumentError
    nil
  end
end
