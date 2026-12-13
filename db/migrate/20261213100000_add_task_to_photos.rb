# A photo taken from the sheet of a task names that task, like a comment (ADR 0016, 0026): on a task of an element,
# it belongs to the element (in its photos) and shows with how to do the task; a task of the house stays its subject.
# The photos of a task of an element move to the element; those joined to a comment of a task of the house are
# remarks, not how to do it: they name no task.
class AddTaskToPhotos < ActiveRecord::Migration[8.1]
  def up
    add_reference :photos, :task, foreign_key: { on_delete: :nullify }, index: false
    add_index :photos, [ :task_id, :taken_at ]

    execute(<<~SQL.squish)
      UPDATE photos SET task_id = subject_id
      WHERE subject_type = 'Task'
        AND EXISTS (SELECT 1 FROM tasks WHERE tasks.id = photos.subject_id)
        AND NOT EXISTS (SELECT 1 FROM comments WHERE comments.photo_id = photos.id)
    SQL
    execute(<<~SQL.squish)
      UPDATE photos SET subject_type = tasks.subject_type, subject_id = tasks.subject_id
      FROM tasks
      WHERE photos.task_id = tasks.id AND tasks.subject_type IS NOT NULL
    SQL
  end

  def down
    execute("UPDATE photos SET subject_type = 'Task', subject_id = task_id WHERE task_id IS NOT NULL")
    remove_reference :photos, :task
  end
end
