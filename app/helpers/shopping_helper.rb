# The shopping list (docs/conception/liste-de-courses.md): each store has its tint, given in turn in the order the
# stores were created (the 1st, the 2nd…), so that a store keeps its color when another one is created and is found at
# a glance; "N'importe où" stays neutral.
module ShoppingHelper
  STORE_TINTS = [ "bg-store-1", "bg-store-2", "bg-store-3", "bg-store-4", "bg-store-5", "bg-store-6" ].freeze

  def store_tint_class(store, stores)
    return "bg-surface" unless store

    STORE_TINTS[stores.sort_by(&:id).index(store) % STORE_TINTS.size]
  end
end
