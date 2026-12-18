# The due date of an occurrence becomes a date (ADR 0033), filled by BackfillDueOnOfTaskOccurrences.
class AddDueOnToTaskOccurrences < ActiveRecord::Migration[8.1]
  def change
    add_column :task_occurrences, :due_on, :date
    add_index :task_occurrences, :due_on, name: "index_task_occurrences_pending_due_on", where: "status = 'pending'"
    add_index :task_occurrences, [ :task_id, :due_on ]
  end
end
