# The agenda, month view (UX review v3, owner decisions 7 and 8): the grid of a month, a mark per day (what is due or
# planned by domain, done or missed for the past ones), and the detail of the day touched under it. Month to month and
# day to day in a Turbo Frame (?month=2026-12&day=2026-12-12).
class AgendaMonthsController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :show?
    @today = Time.zone.today
    @month = month_param || @today.beginning_of_month
    @day = day_param || (@today if @today.beginning_of_month == @month)
    @weeks = (@month.beginning_of_week..@month.end_of_month.end_of_week).each_slice(7).to_a
    @days = CalendarQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
      .call(household_ids: @household.id, from: @weeks.first.first, to: @weeks.last.last, today: @today)
  end

  private

  # "2026-12", within a sane range; anything else is the current month.
  def month_param
    year, month = params[:month].to_s.match(/\A(\d{4})-(\d{2})\z/)&.captures&.map(&:to_i)
    Date.new(year, month, 1) if year&.between?(2000, 2100) && month&.between?(1, 12)
  end

  # A day shown in the grid of the month (a day of the weeks around it too).
  def day_param
    day = Date.iso8601(params[:day].to_s)
    day if day.between?(@month.beginning_of_week, @month.end_of_month.end_of_week)
  rescue Date::Error
    nil
  end
end
