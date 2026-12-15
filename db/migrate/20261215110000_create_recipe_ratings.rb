# The opinion of a member on a recipe (ADR 0031): 0 "Bof", 1 "On aime", 2 "On adore", one per account. The opinion goes
# with the account (cascade): nobody is left to show it as theirs once the account is deleted.
class CreateRecipeRatings < ActiveRecord::Migration[8.1]
  def change
    create_table :recipe_ratings do |t|
      t.references :recipe, null: false, foreign_key: { on_delete: :cascade }
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.integer :value, null: false
      t.timestamps
    end
    add_index :recipe_ratings, [ :recipe_id, :user_id ], unique: true
  end
end
