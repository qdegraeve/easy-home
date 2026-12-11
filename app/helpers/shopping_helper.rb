# The shopping list (docs/conception/liste-de-courses.md): each store is a poster in its ink, given in turn in the order
# the stores were created (the 1st, the 2nd…), so that a store keeps its color when another one is created and is found
# at a glance; "N'importe où" stays cream.
module ShoppingHelper
  STORE_INKS = [ :yellow, :green, :pink, :sky, :orange, :lilac ].freeze

  def store_ink(store, stores)
    return :cream unless store

    STORE_INKS[stores.sort_by(&:id).index(store) % STORE_INKS.size]
  end

  # With a chip chosen, only that store and "N'importe où" are shown; the same rule as store_filter_controller.js, for
  # the first rendering.
  def store_shown?(store, selected_store)
    selected_store.nil? || store.nil? || store == selected_store
  end
end
