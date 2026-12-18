require "rails_helper"
require Rails.root.join("db/migrate/20261217122644_backfill_due_on_of_task_occurrences")
require Rails.root.join("db/migrate/20261217122645_remove_due_at_from_task_occurrences")

# Data transformation (docs/tests.md): due_at, the start of the due day in Indian/Reunion whatever the household,
# becomes that day; back down, the same moment again.
RSpec.describe BackfillDueOnOfTaskOccurrences do
  let(:migration) { described_class.new.tap { _1.verbose = false } }
  let(:remove_due_at) { RemoveDueAtFromTaskOccurrences.new.tap { _1.verbose = false } }

  def due_at_of(occurrence)
    TaskOccurrence.connection.select_value("SELECT due_at FROM task_occurrences WHERE id = #{occurrence.id}")
  end

  it "reads due_at in Indian/Reunion, even for a household elsewhere, and writes it back the same" do
    reunion = create(:task_occurrence, due_on: Date.new(2026, 12, 1))
    paris = create(:task_occurrence, due_on: Date.new(2026, 12, 1))
    paris.task.household.update!(time_zone: "Europe/Paris")

    remove_due_at.down
    migration.down
    expect([ due_at_of(reunion), due_at_of(paris) ]).to all(eq(Time.utc(2026, 11, 30, 20, 0)))

    TaskOccurrence.update_all(due_on: nil)
    migration.up
    remove_due_at.up

    TaskOccurrence.reset_column_information
    expect([ reunion.reload.due_on, paris.reload.due_on ]).to all(eq(Date.new(2026, 12, 1)))
  end
end
