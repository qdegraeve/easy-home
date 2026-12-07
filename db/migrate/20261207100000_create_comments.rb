# Comments on a plant, an equipment or a task of the house (ADR 0026): written from a task of an element, a comment
# belongs to the element and names the task. The author and the task may go; the comment stays.
class CreateComments < ActiveRecord::Migration[8.1]
  def change
    create_table :comments do |t|
      t.references :household, null: false, foreign_key: true
      t.references :author, foreign_key: { to_table: :users, on_delete: :nullify }
      t.references :subject, polymorphic: true, null: false, index: false
      t.references :task, foreign_key: { on_delete: :nullify }, index: false
      t.references :photo, foreign_key: { on_delete: :nullify }
      t.text :body, null: false
      t.timestamps
    end
    add_index :comments, [ :subject_type, :subject_id, :created_at ]
    add_index :comments, [ :task_id, :created_at ]
  end
end
