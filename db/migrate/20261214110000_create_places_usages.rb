# How many places the household looked up through Google Places in a month (ADR 0030): the monthly cap of Place
# Details calls. A table rather than the cache, which is empty in test and lost on restart.
class CreatePlacesUsages < ActiveRecord::Migration[8.1]
  def change
    create_table :places_usages do |t|
      t.references :household, null: false, foreign_key: true, index: false
      t.date :month, null: false
      t.integer :details_count, null: false, default: 0
      t.timestamps
    end
    add_index :places_usages, [ :household_id, :month ], unique: true
  end
end
