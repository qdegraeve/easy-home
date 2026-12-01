# The agenda, tasks view (UX review v3, owner decision 3): every active task of the household, whatever its subject,
# grouped by subject (the house, each equipment, then the plants), with its rhythm in words and its next date. The
# waterings, one per plant, are summed up on one line. Pills filter one group (?filter=house, plants, equipment-12).
class AgendaTasksController < ApplicationController
  Group = Data.define(:key, :title, :tasks, :subject)

  def index
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :show?
    # A guest with nothing to see is told why, as on the list view (ADR 0019).
    @guest = @household.members.guest.find_by(user: Current.user)
    tasks = load_tasks
    @last_done_at = Task.last_done_at_by_id(tasks.select(&:on_demand?))
    @waterings = tasks.select(&:watering?)
    @groups = build_groups(tasks.reject(&:watering?))
    @task_count = tasks.size
    @filter = params[:filter].presence_in(@groups.map(&:key))
  end

  private

  # Active and still to do (a one-off task once done is gone), or done when needed (never an open occurrence). The
  # tasks of an archived plant are stopped (Plants::Archive): not here.
  def load_tasks
    scope = policy_scope(Task).where(household: @household).active.left_joins(:pending_occurrence)
    scope.on_demand.or(scope.where.not(task_occurrences: { id: nil }))
      .includes(:pending_occurrence, :subject).to_a
      .sort_by do |task|
        [ task.on_demand? ? 1 : 0, task.pending_occurrence&.due_at.to_i, sort_key(task.title), task.id ]
      end
  end

  # The house first, then each equipment by name, then the plants (their other tasks: the waterings are one line).
  def build_groups(tasks)
    by_subject = tasks.group_by(&:subject_type)
    groups = []
    groups << Group.new("house", t(".house"), by_subject[nil], nil) if by_subject[nil]
    by_subject.fetch("Equipment", []).group_by(&:subject).sort_by { |equipment, _| sort_key(equipment.name) }
      .each { |equipment, list| groups << Group.new("equipment-#{equipment.id}", equipment.name, list, equipment) }
    plant_tasks = by_subject.fetch("Plant", [])
    groups << Group.new("plants", t(".plants"), plant_tasks, nil) if plant_tasks.any? || @waterings.any?
    groups
  end

  # "Évier" between "Douche" and "Volet", whatever the case.
  def sort_key(text)
    I18n.transliterate(text).downcase
  end
end
