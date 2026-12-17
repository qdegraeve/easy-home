# What is good to know about a recipe (the equipment, how it keeps, tips), shown in its Infos. Optional.
class AddGoodToKnowToRecipes < ActiveRecord::Migration[8.1]
  def change
    add_column :recipes, :good_to_know, :text
  end
end
