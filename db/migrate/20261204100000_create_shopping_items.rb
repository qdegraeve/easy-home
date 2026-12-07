# The shopping list of a household (docs/conception/liste-de-courses.md): one list, a line per article. The key is the
# normalized name: an article is only once in the list. A cleared line (cleared_at) is kept until the next clearing,
# for "Annuler", and comes back to life when the article is typed again.
class CreateShoppingItems < ActiveRecord::Migration[8.1]
  def change
    create_table :shopping_items do |t|
      t.references :household, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.string :key, null: false
      t.string :quantity
      t.references :added_by, foreign_key: { to_table: :users, on_delete: :nullify }
      t.datetime :checked_at
      t.references :checked_by, foreign_key: { to_table: :users, on_delete: :nullify }
      t.datetime :cleared_at
      t.timestamps
    end
    add_index :shopping_items, [ :household_id, :key ], unique: true
  end
end
