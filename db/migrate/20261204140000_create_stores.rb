# Where an article is bought (docs/conception/liste-de-courses.md, § 2): the stores of a household, created as it
# goes ("Leclerc", "Pharmacie"). An article has a store or none ("N'importe où"), and an aisle, a free text proposed
# from a short list. Deleting a store puts its articles back in "N'importe où".
class CreateStores < ActiveRecord::Migration[8.1]
  def change
    create_table :stores do |t|
      t.references :household, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.timestamps
    end
    add_index :stores, "household_id, lower(name)", unique: true, name: "index_stores_on_household_and_name"

    add_reference :shopping_items, :store, foreign_key: { on_delete: :nullify }
    add_column :shopping_items, :aisle, :string
  end
end
