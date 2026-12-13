# The history of the household (UX review v3, "Organisation en trois onglets"): one row per active task, with the last
# time it was done (by whom) and whether it is often late, the most recently done first, the tasks never done last.
# The waterings, one per plant, are summed up in one item that keeps their rows (a search finds the plant's own).
# Like CalendarQuery, it returns items, not a relation: they sum up the occurrences of each task.
class TaskHistoryQuery
  # Often late: at least OFTEN_LATE passages late (done after their day, or missed) over the last LATE_WINDOW.
  OFTEN_LATE = 3
  LATE_WINDOW = 2.months

  Row = Data.define(:task, :last_done, :often_late)

  Waterings = Data.define(:rows) do
    def last_done
      rows.filter_map(&:last_done).max_by(&:completed_at)
    end
  end

  def initialize(tasks: Task.all, occurrences: TaskOccurrence.all)
    @tasks = tasks
    @occurrences = occurrences
  end

  def call(household_ids:, today: Time.zone.today)
    tasks = @tasks.where(household_id: household_ids).active.includes(subject: Photo::FACE_INCLUDES).to_a
    last_done = last_done_by_task(tasks)
    late = late_counts(tasks, today)
    rows = tasks.map do |task|
      Row.new(task:, last_done: last_done[task.id], often_late: !task.on_demand? && late[task.id].to_i >= OFTEN_LATE)
    end
    waterings, others = rows.partition { |row| row.task.watering? }
    items = others + (waterings.any? ? [ Waterings.new(rows: sort(waterings)) ] : [])
    sort(items)
  end

  private

  # The last completion of each task, with who did it.
  def last_done_by_task(tasks)
    @occurrences.done.where(task: tasks).select("DISTINCT ON (task_occurrences.task_id) task_occurrences.*")
      .order(:task_id, completed_at: :desc, id: :desc).includes(:completed_by).index_by(&:task_id)
  end

  # Due dates late since the window started, by task: missed, or done a day after the one due (in the household's
  # zone). A miss reopened then done late (Tasks::MarkMissed) is two occurrences of one due date: counted once.
  def late_counts(tasks, today)
    @occurrences.where(task: tasks, status: %i[done missed]).where(due_at: (today - LATE_WINDOW).beginning_of_day..)
      .pluck(:task_id, :status, :due_at, :completed_at)
      .select { |_, status, due_at, completed_at| status == "missed" || completed_at.to_date > due_at.to_date }
      .map { |task_id, _, due_at, _| [ task_id, due_at.to_date ] }.uniq.map(&:first).tally
  end

  # The most recently done first, then the tasks never done by title (accents aside).
  def sort(items)
    items.sort_by do |item|
      done_at = item.last_done&.completed_at
      task = item.task if item.is_a?(Row)
      [ done_at ? 0 : 1, -done_at.to_i, HistoryHelper.searchable(task&.title.to_s), task&.id.to_i ]
    end
  end
end
