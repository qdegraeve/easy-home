# The agenda, list view (UX review v3): the week at a glance, yesterday folded at the top (what was done, by whom, and
# what was not), then late, today (to do, then done, undoable), tomorrow, this week and the next days.
class HomeController < ApplicationController
  # The open tasks shown ahead: a week.
  UPCOMING_DAYS = 7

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
    occurrences = DueOccurrencesQuery.new(policy_scope(TaskOccurrence))
      .call(household_ids: @household.id, days_ahead: UPCOMING_DAYS)
      .includes(task: { subject: :location }).order(:due_at, :id).to_a
    group_by_day(occurrences)
    load_done_today
    load_yesterday(occurrences)
    # Something done or missed lately is something to show too, with its "Annuler".
    @has_content ||= @yesterday.any? || @done_today.any?
    load_week(occurrences)
    load_nothing_due_details if @late.empty? && @due_today.empty?
    load_rain
  end

  private

  # Late, today, tomorrow, the rest of this week (to Sunday), then the next days (from Monday, after tomorrow: on a
  # Sunday, Monday is tomorrow).
  def group_by_day(occurrences)
    today = Time.zone.today
    by_day = occurrences.group_by { |occurrence| occurrence.due_at.to_date }
    pick = ->(range) { by_day.select { |day, _| range.cover?(day) }.values.flatten }
    @late = pick.(..today.yesterday)
    @due_today = by_day.fetch(today, [])
    @tomorrow = by_day.fetch(today.tomorrow, [])
    @this_week = pick.((today + 2)..today.end_of_week)
    @next_days = pick.([ today.end_of_week + 1, today + 2 ].max..)
  end

  def household_occurrences
    policy_scope(TaskOccurrence).joins(:task).where(tasks: { household_id: @household.id })
  end

  # "Hier · 4 faits, 1 non fait": done yesterday (undoable), and noted as missed since yesterday (Tasks::MarkMissed
  # notes a task the night it goes past its tolerance, whatever its due date), unless it is open again in the late
  # list (a flexible task reopened after a miss is said once, where it can be done).
  def load_yesterday(occurrences)
    yesterday = Time.zone.yesterday
    done = household_occurrences.done.where(completed_at: yesterday.all_day)
    missed = household_occurrences.missed.where(completed_at: yesterday.beginning_of_day..)
    reopened = occurrences.select(&:reopened_after_miss).to_set(&:task_id)
    @yesterday = done.or(missed).includes(:completed_by, task: :subject).order(completed_at: :desc, id: :desc).to_a
      .reject { |occurrence| occurrence.missed? && reopened.include?(occurrence.task_id) }
  end

  # The days of this week (Monday to Sunday) with something on them: due, done or missed.
  def load_week(occurrences)
    @week = Time.zone.today.all_week
    done_on = household_occurrences.done.where(completed_at: @week.first.beginning_of_day..@week.last.end_of_day)
      .pluck(:completed_at).map(&:to_date)
    missed_on = household_occurrences.missed.where(due_at: @week.first.beginning_of_day..@week.last.end_of_day)
      .pluck(:due_at).map(&:to_date)
    due_on = occurrences.map { |occurrence| [ occurrence.due_at.to_date, Time.zone.today ].max }
    @busy_days = (done_on + missed_on + due_on).to_set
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
      .where(completed_at: Time.zone.today.all_day).includes(:completed_by, task: :subject)
      .order(completed_at: :desc, id: :desc).to_a
  end

  # For the "nothing to do" state: the next task when none comes in the next days.
  def load_nothing_due_details
    @next_occurrence = policy_scope(TaskOccurrence).pending.joins(:task)
      .where(tasks: { household_id: @household.id, active: true })
      .includes(task: :subject).order(:due_at, :id).first
  end
end
