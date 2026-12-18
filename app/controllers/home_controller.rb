# Today, the first view of the Tâches tab (UX review v3, "Organisation en trois onglets"): what is late, what is left
# to do today, what was done today (undoable), then the tasks done when needed, with their "Fait". The days around are
# in the agenda (AgendaWeeksController, AgendaMonthsController), the tasks one by one in the history; on a computer,
# the next days are beside the list too.
class HomeController < ApplicationController
  NEXT_DAYS = 5
  MAX_OTHER_HOUSEHOLDS = 3

  def show
    # The morning digest opens today on the household it cites first; the clean address then, so that a reload or the
    # pull to refresh does not switch again.
    return redirect_to(today_path) if select_household_from_params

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
      .includes(task: { subject: [ :location, Photo::FACE_INCLUDES ] }).order(:due_at, :id).to_a
    TaskOccurrence.preload_last_closed_at(due) # the "Fait" menus of its posters and rows (DoneMenuComponent)
    @items = TodayItem.list(due)
    @late, @due_today = due.partition { |occurrence| occurrence.due_at.to_date < @today }
    load_done_today
    load_on_demand
    @has_content ||= @done_today.any?
    load_nothing_due_details if @due_today.empty?
    load_next_days if @has_content && !hotwire_native_app?
    load_rain
    load_other_households_due
  end

  private

  # ?household=<id>: that household becomes the active one. An id out of the user's scope is ignored, and so is a
  # prefetched request (switch_household!). Whether there was one to select.
  def select_household_from_params
    return false if params[:household].blank? || prefetch_request?

    household = policy_scope(Household).find_by(id: params[:household])
    switch_household!(household) if household
    household.present?
  end

  # The other followed households with something due today or late, for the lines "Chez Paul aussi : 4 tâches" at the
  # top: only what the account may do (guests: what is opened to them, during their period), the first three by name
  # as the database orders them. One grouped query, whatever the number of households.
  def load_other_households_due
    other_ids = Current.user.household_members.notified.where.not(household_id: @household.id).select(:household_id)
    counts = DueOccurrencesQuery.new(policy_scope(TaskOccurrence)).call(household_ids: other_ids, today: @today)
      .group("tasks.household_id").count
    households = policy_scope(Household).where(id: counts.keys).order(:name, :id).limit(MAX_OTHER_HOUSEHOLDS)
    @other_households_due = households.map { |household| [ household, counts.fetch(household.id) ] }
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
      .where(completed_at: @today.all_day).includes(:completed_by, task: { subject: Photo::FACE_INCLUDES })
      .order(completed_at: :desc, id: :desc).to_a
  end

  # "Quand il le faut": the tasks without a date (the dishwasher salt), each with its "Fait" and its last time; they
  # are nowhere else in a list (neither due nor planned).
  def load_on_demand
    @on_demand_tasks = policy_scope(Task).where(household: @household).active.on_demand
      .includes(subject: Photo::FACE_INCLUDES)
      .sort_by { |task| HistoryHelper.searchable(task.title) }
    @last_done_at = Task.last_done_at_by_id(@on_demand_tasks)
  end

  # "Les prochains jours", beside the list on a computer (desktop mockups): the days after today as in the agenda.
  # Never in the Android app, whose screen is a phone's.
  def load_next_days
    @next_days = @today.tomorrow..(@today + NEXT_DAYS)
    @next_entries = CalendarQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
      .call(household_ids: @household.id, from: @next_days.first, to: @next_days.last, today: @today)
  end

  # For the "nothing to do today" state: the next task to come.
  def load_nothing_due_details
    @next_occurrence = policy_scope(TaskOccurrence).pending.joins(:task)
      .where(tasks: { household_id: @household.id, active: true })
      .where(due_at: @today.tomorrow.beginning_of_day..)
      .includes(task: :subject).order(:due_at, :id).first
  end
end
