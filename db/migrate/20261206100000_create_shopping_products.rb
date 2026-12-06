# The catalogue of a household (docs/conception/liste-de-courses.md, § 5 and 7): every article it has typed, with the
# last store and aisle chosen for it and how many times it was bought. It ranges an article typed again by itself and
# feeds the autocomplete, sent with the page. Filled as the list is used: no screen of its own.
class CreateShoppingProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :shopping_products do |t|
      t.references :household, null: false, foreign_key: true, index: false
      t.string :key, null: false
      t.string :name, null: false
      t.references :store, foreign_key: { on_delete: :nullify }
      t.string :aisle
      t.integer :purchases_count, null: false, default: 0
      t.datetime :last_added_at, null: false
      t.timestamps
    end
    add_index :shopping_products, [ :household_id, :key ], unique: true
    add_index :shopping_products, [ :household_id, :last_added_at ]
  end
end
