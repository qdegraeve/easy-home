# The agenda, month view (UX review v3, decisions 7, 8 and those of December 1st): the grid of a month, a mark per day
# (what is due or planned by domain, done, late or missed for the past ones), each day opening itself
# (AgendaDaysController), and the red badge of what is late. ?month=2026-12 shows another month.
class AgendaMonthsController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :show?
    today = Time.zone.today
    @month = month_param || today.beginning_of_month
    @weeks = (@month.beginning_of_week..@month.end_of_month.end_of_week).each_slice(7).to_a
    @days = CalendarQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
      .call(household_ids: @household.id, from: @weeks.first.first, to: @weeks.last.last, today:)
    @late_count = DueOccurrencesQuery.new(policy_scope(TaskOccurrence)).call(household_ids: @household.id)
      .where(due_at: ...today.beginning_of_day).count
  end

  private

  # "2026-12", within a sane range; anything else is the current month.
  def month_param
    year, month = params[:month].to_s.match(/\A(\d{4})-(\d{2})\z/)&.captures&.map(&:to_i)
    Date.new(year, month, 1) if year&.between?(2000, 2100) && month&.between?(1, 12)
  end
end
