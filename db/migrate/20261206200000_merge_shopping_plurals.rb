# The key of an article now takes singular and plural alike (Shopping::NameKey: "avocats" = "avocat"). The keys of
# the lists and catalogues are computed again; two lines that become the same article are merged:
# - in a list, the one still to buy is kept (else the one in the basket, else the most recent);
# - in a catalogue, the most recently added is kept, with the purchases of both, and the store and aisle learned by
#   the other when it has none.
# Nothing to undo: the old keys only differed by these duplicates.
class MergeShoppingPlurals < ActiveRecord::Migration[8.1]
  class Item < ActiveRecord::Base
    self.table_name = "shopping_items"
  end

  class Product < ActiveRecord::Base
    self.table_name = "shopping_products"
  end

  def up
    Item.transaction do
      merge(Item) { |items| items.max_by { |item| [ item_rank(item), item.updated_at ] } }
      merge(Product) do |products|
        by_recency = products.sort_by(&:last_added_at).reverse
        survivor = by_recency.first
        survivor.purchases_count = products.sum(&:purchases_count)
        survivor.store_id ||= by_recency.filter_map(&:store_id).first
        survivor.aisle ||= by_recency.filter_map(&:aisle).first
        survivor
      end
    end
  end

  def down
  end

  private

  # The rows of a household that now have the same key: one survives (chosen by the block), the others go.
  def merge(model)
    groups = model.all.to_a.group_by { |row| [ row.household_id, Shopping::NameKey.call(row.name) ] }
    groups.each do |(_household_id, key), rows|
      survivor = yield(rows)
      model.where(id: rows.map(&:id) - [ survivor.id ]).delete_all
      survivor.key = key
      survivor.save!(touch: false)
    end
  end

  # To buy, then in the basket, then cleared.
  def item_rank(item)
    return 0 if item.cleared_at
    return 1 if item.checked_at

    2
  end
end
