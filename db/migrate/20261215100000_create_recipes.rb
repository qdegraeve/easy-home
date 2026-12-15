# The recipes of the household (ADR 0031, "Cuisine"): in clear, the ingredients and the steps as typed, one per line.
class CreateRecipes < ActiveRecord::Migration[8.1]
  def change
    create_table :recipes do |t|
      t.references :household, null: false, foreign_key: true
      t.references :created_by, foreign_key: { to_table: :users, on_delete: :nullify }
      t.string :name, null: false, limit: 100
      t.string :course, null: false, default: "main"
      t.string :difficulty, null: false, default: "easy"
      t.integer :prep_minutes, null: false, default: 0
      t.integer :cook_minutes, null: false, default: 0
      t.integer :servings, null: false, default: 4
      t.boolean :vegetarian, null: false, default: false
      t.text :ingredients
      t.text :steps
      t.string :source, limit: 300
      t.string :source_url, limit: 500
      t.timestamps
    end
  end
end
