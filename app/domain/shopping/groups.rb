module Shopping
  # How the list is shown (docs/conception/liste-de-courses.md, § 2): by store, in the order of the stores, then
  # "N'importe où" (no store); inside each, by aisle, in the order of Shopping::Aisles, "Sans rayon" last. With a store
  # chosen, only that store and "N'importe où" (an article found anywhere). The articles keep their own order inside
  # an aisle. Plain Ruby: articles answer store_id and aisle, stores answer id.
  class Groups
    Group = Data.define(:store, :aisles)

    def initialize(items:, stores:, aisles:, selected: nil)
      @items = items
      @stores = stores
      @aisles = aisles
      @selected = selected
    end

    # [Group(store, [[aisle, items], …]), …], store nil for "N'importe où"; empty groups left out.
    def to_a
      shown_stores.filter_map do |store|
        items = @items.select { |item| item.store_id == store&.id }
        Group.new(store:, aisles: by_aisle(items)) if items.any?
      end
    end

    # The same with the stores without articles too (aisles empty), in their place: the columns of a computer, where
    # an article is added into its store. "N'importe où" only with articles.
    def columns
      shown_stores.filter_map do |store|
        items = @items.select { |item| item.store_id == store&.id }
        Group.new(store:, aisles: by_aisle(items)) if store || items.any?
      end
    end

    private

    def shown_stores
      (@selected ? [ @selected ] : @stores) + [ nil ]
    end

    def by_aisle(items)
      items.group_by(&:aisle).sort_by { |aisle, _| Aisles.rank(aisle, @aisles) }
    end
  end
end
