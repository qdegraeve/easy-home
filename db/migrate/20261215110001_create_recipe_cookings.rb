# A "faite le" of a recipe (ADR 0031): a day, in the time zone of the household, and who cooked it. The day stays once
# the account is gone (nullify), like a task done by a former member.
class CreateRecipeCookings < ActiveRecord::Migration[8.1]
  def change
    create_table :recipe_cookings do |t|
      t.references :recipe, null: false, foreign_key: { on_delete: :cascade }
      t.references :cooked_by, foreign_key: { to_table: :users, on_delete: :nullify }
      t.date :cooked_on, null: false
      t.timestamps
    end
    add_index :recipe_cookings, [ :recipe_id, :cooked_by_id, :cooked_on ], unique: true
  end
end
