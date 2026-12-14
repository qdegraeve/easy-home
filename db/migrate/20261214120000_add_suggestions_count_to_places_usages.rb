# The Autocomplete calls of the month (ADR 0030): abandoned sessions bill them one by one, so they have a cap too.
class AddSuggestionsCountToPlacesUsages < ActiveRecord::Migration[8.1]
  def change
    add_column :places_usages, :suggestions_count, :integer, null: false, default: 0
  end
end
