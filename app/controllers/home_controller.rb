# The agenda, week view (UX review v3, decisions of December 1st): the 7 days of a week with their marks, each opening
# its day (AgendaDaysController), then today right under it (to do, then done, undoable), and a badge for what is late
# (AgendaLateController). ?week=2026-12-07 shows another week; today stays under it.
class HomeController < ApplicationController
  def show
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household
    # A guest outside their period sees nothing: the page says when it starts or ended (ADR 0019).
    @guest = @household.members.guest.find_by(user: Current.user)
    # Something to follow: a plant, or a task of any kind (the house's own, without plants).
    @has_plants = policy_scope(Plant).where(household: @household).active.exists?
    tasks = policy_scope(Task).where(household: @household)
    @has_content = @has_plants || tasks.to_do.exists? || tasks.active.on_demand.exists?
    @today = Time.zone.today
    due = DueOccurrencesQuery.new(policy_scope(TaskOccurrence)).call(household_ids: @household.id)
      .includes(task: { subject: :location }).order(:due_at, :id).to_a
    @late, @due_today = due.partition { |occurrence| occurrence.due_at.to_date < @today }
    load_done_today
    load_week
    # Something done or missed lately is something to show too, in the week.
    @has_content ||= @done_today.any? || @days.any?
    load_nothing_due_details if @due_today.empty?
    load_rain
  end

  private

  # The week shown (Monday to Sunday) and its days, marked like the month view (CalendarQuery).
  def load_week
    monday = begin
      Date.iso8601(params[:week].to_s).beginning_of_week
    rescue ArgumentError
      @today.beginning_of_week
    end
    @week = monday..monday.end_of_week
    @days = CalendarQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
      .call(household_ids: @household.id, from: @week.first, to: @week.last, today: @today)
  end

  # The last evening's rain, when it watered or postponed plants (Plants::RecordRain): said once at the top, with the
  # plants it concerned, so that a watering gone from the list is not a surprise.
  def load_rain
    rainfall = @household.rainfalls.where(fell_on: Time.zone.yesterday..).order(fell_on: :desc).first
    return unless rainfall&.effect

    status = rainfall.effect == :watered ? :done : :postponed
    names = policy_scope(TaskOccurrence).by_rain.where(status:, completed_at: rainfall.fell_on.all_day)
      .joins(:task).where(tasks: { household_id: @household.id, template_key: Plant::WATERING_TEMPLATE_KEY })
      .includes(task: :subject).filter_map { |occurrence| occurrence.task.subject&.name }
      .sort_by { |name| I18n.transliterate(name).downcase }
    @rain = { rainfall:, names: } if names.any?
  end

  # "Fait aujourd'hui": what was done today in the household, by whom, undoable, so that a task gone from the list
  # can be found again (UX review).
  def load_done_today
    @done_today = policy_scope(TaskOccurrence).done.joins(:task).where(tasks: { household_id: @household.id })
      .where(completed_at: @today.all_day).includes(:completed_by, task: :subject)
      .order(completed_at: :desc, id: :desc).to_a
  end

  # For the "nothing to do today" state: the next task to come.
  def load_nothing_due_details
    @next_occurrence = policy_scope(TaskOccurrence).pending.joins(:task)
      .where(tasks: { household_id: @household.id, active: true })
      .where(due_at: @today.tomorrow.beginning_of_day..)
      .includes(task: :subject).order(:due_at, :id).first
  end
end
