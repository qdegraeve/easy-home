# due_at held the start of the due day in the application time zone, Indian/Reunion, whatever the household (ADR 0033):
# due_on is that day. Back down, due_at is the start of that day in the same time zone again, as the code before reads
# it, and required again.
class BackfillDueOnOfTaskOccurrences < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL.squish
      UPDATE task_occurrences
      SET due_on = ((due_at AT TIME ZONE 'UTC') AT TIME ZONE 'Indian/Reunion')::date
    SQL
  end

  def down
    execute <<~SQL.squish
      UPDATE task_occurrences
      SET due_at = (due_on::timestamp AT TIME ZONE 'Indian/Reunion') AT TIME ZONE 'UTC'
    SQL
    change_column_null :task_occurrences, :due_at, false
  end
end
