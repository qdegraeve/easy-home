module Shopping
  # How the list is shown (docs/conception/liste-de-courses.md, § 2): by store, in the order of the stores, then
  # "N'importe où" (no store); inside each, by aisle, in the order of Shopping::Aisles, "Sans rayon" last. The articles
  # keep their own order inside an aisle. Every store is there: the chip chosen hides the others in the page itself
  # (store_filter_controller.js). Plain Ruby: articles answer store_id and aisle, stores answer id.
  class Groups
    Group = Data.define(:store, :aisles)

    def initialize(items:, stores:, aisles:)
      @items = items
      @stores = stores
      @aisles = aisles
    end

    # [Group(store, [[aisle, items], …]), …], store nil for "N'importe où". The stores without articles too (aisles
    # empty), in their place: the columns of a computer, where an article is added into its store. "N'importe où" only
    # with articles.
    def columns
      (@stores + [ nil ]).filter_map do |store|
        items = @items.select { |item| item.store_id == store&.id }
        Group.new(store:, aisles: by_aisle(items)) if store || items.any?
      end
    end

    private

    def by_aisle(items)
      items.group_by(&:aisle).sort_by { |aisle, _| Aisles.rank(aisle, @aisles) }
    end
  end
end
