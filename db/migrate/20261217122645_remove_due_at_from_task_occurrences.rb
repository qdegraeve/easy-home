# due_on replaces due_at (ADR 0033). Back down, due_at comes back empty, filled by BackfillDueOnOfTaskOccurrences#down.
class RemoveDueAtFromTaskOccurrences < ActiveRecord::Migration[8.1]
  def up
    change_column_null :task_occurrences, :due_on, false
    remove_column :task_occurrences, :due_at
  end

  def down
    add_column :task_occurrences, :due_at, :datetime
    add_index :task_occurrences, :due_at, name: "index_task_occurrences_pending_due_at", where: "status = 'pending'"
    add_index :task_occurrences, [ :task_id, :due_at ]
    change_column_null :task_occurrences, :due_on, true
  end
end
