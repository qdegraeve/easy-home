# Manual tasks, of a plant (fertilizer, pruning…), of an equipment or of the house itself (bins…), and the task
# sheet: what to do, how ("Comment faire"), when, with "Fait" and "Reporter". The subject comes from the URL only
# (plants/:plant_id/tasks, equipment/:equipment_id/tasks), through policy_scope; a task without one belongs to the
# current household.
class TasksController < ApplicationController
  include TaskSheetReturn

  SUBJECTS = { plant_id: Plant, equipment_id: Equipment }.freeze
  # The unit offered for "every N…": days for a plant (fertilizer every 14 days), months for an equipment (the filter
  # every month), weeks for the house (the bins).
  DEFAULT_UNITS = { "Plant" => "days", "Equipment" => "months", nil => "weeks" }.freeze

  before_action :load_target, only: [ :new, :create ]

  PASSAGES = 30

  def show
    @task = find_task
    @occurrence = @task.pending_occurrence
    @last_done_at = @task.occurrences.done.maximum(:completed_at)
    # A miss still to catch up ("Je l'ai fait"): the bins taken out but not noted (Task#catchable?).
    last_closed = @task.last_closed_occurrence
    @catchable_miss = last_closed if last_closed && @task.catchable?(last_closed)
    @photos = @task.photos.with_attached_image.to_a
    # Written from its sheet: on a task of an element, they belong to the element (ADR 0026).
    @comments = policy_scope(Comment).where(task: @task).newest_first
      .includes(:author, :subject, photo: { image_attachment: :blob }).to_a
    # A task of the house itself, on a computer: the other tasks of the house beside its sheet.
    if @task.subject.nil?
      house_tasks = policy_scope(Task).where(household: @task.household).without_subject
      @house_tasks = house_tasks.to_do.includes(:pending_occurrence).order("task_occurrences.due_on", :id).to_a +
        house_tasks.active.on_demand.order(:title).to_a
    end
    # Its passages, newest first (UX review v3, "Organisation en trois onglets"): when, by whom, on time or late.
    @passages = @task.occurrences.where(status: %i[done missed postponed]).includes(:completed_by)
      .order(completed_at: :desc, id: :desc).limit(PASSAGES).to_a
  end

  # A suggestion of the catalogue (?suggestion=bins.yellow) prefills the form of a task of the house; unknown, or for a
  # plant, it is ignored. ?on=2026-12-12: added from a day of the agenda, its first date (UX review v3).
  def new
    suggestion = suggestions.find { |offered| offered.key == params[:suggestion] }
    @form = if suggestion
      TaskForm.from_suggestion(suggestion)
    else
      TaskForm.new(due_on: Time.zone.today, unit: DEFAULT_UNITS.fetch(@subject&.class&.name))
    end
    @form.due_on = @on if @on
    @suggestions = suggestions.reject { |offered| offered == suggestion }
  end

  # Back where the task was added from (?return_to=, Tâches or the agenda), else to its subject: in the Android app the
  # form, a modal, is dismissed and the screen under it shows the toast (like the task sheet).
  def create
    result = Tasks::Add.new.call(subject: @subject, household: @household, params: task_params)

    if result.success?
      notice = t(".success", title: result.value!.title)
      return close_task_sheet(@return_to, notice) if @return_to

      redirect_to back_path(result.value!), notice:
    else
      code, @form = result.failure
      return forbidden if code == :subject_archived # the subject was archived meanwhile

      @suggestions = suggestions
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @task = find_task(:update?)
    @form = TaskForm.from(@task)
  end

  # Back to the sheet the edit was opened from, which shows the changes.
  def update
    @task = find_task(:update?)
    result = Tasks::Update.new.call(task: @task, params: task_params)

    if result.success?
      redirect_to task_path(@task), notice: t(".success", title: @task.title)
    else
      _code, @form = result.failure
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    task = find_task(:destroy?)
    task.destroy!
    notice = t(".success", title: task.title)
    return close_task_sheet(back_path(task), notice) if from_task_sheet?

    redirect_to back_path(task), notice:, status: :see_other
  end

  private

  # The subject from the path (never from the body or the query), and the household the new task belongs to.
  def load_target
    key, model = SUBJECTS.find { |param, _| request.path_parameters.key?(param) }
    @subject = policy_scope(model).find(request.path_parameters[key]) if key
    @household = @subject&.household || current_household
    return redirect_to(new_household_path) unless @household

    authorize Task.new(household: @household, subject: @subject), :create?
    use_time_zone_of!(@household)
    @on = on_param
    @return_to = helpers.safe_return_path(params[:return_to])
  end

  # The day the task was added from (?on=2026-12-12), today or later; nil otherwise.
  def on_param
    day = Date.iso8601(params[:on].to_s)
    day if day >= Time.zone.today && day.year <= 2100
  rescue ArgumentError
    nil
  end

  # The suggestions for the subject (an equipment's kind, the house; none for a plant), but for those already added.
  def suggestions
    @available_suggestions ||= begin
      tasks = @subject ? @subject.tasks : @household.tasks.without_subject
      Catalogue.suggestions_for(@subject, existing_keys: tasks.used_suggestion_keys)
    end
  end

  def find_task(query = :show?)
    task = policy_scope(Task).find(params[:id])
    authorize task, query
    use_time_zone_of!(task.household)
    task
  end

  # The subject's page, or the list of the house tasks.
  def back_path(task)
    task.subject ? polymorphic_path(task.subject) : house_tasks_path
  end

  def task_params
    params.expect(
      task: [ :title, :recurrence_type, :due_on, :interval, :unit, :critical, :reminder_time,
              :instructions, :suggestion_key, weekdays: [] ]
    )
  end
end
