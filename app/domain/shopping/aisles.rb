module Shopping
  # The aisles proposed for an article, in the order of a walk through a supermarket; a household can type others,
  # which come after them (docs/conception/liste-de-courses.md, § 2). An aisle is a text: no table.
  module Aisles
    PROPOSED = [
      "Fruits et légumes", "Boulangerie", "Frais", "Boucherie et poisson", "Épicerie", "Boissons", "Surgelés",
      "Hygiène", "Entretien", "Bébé", "Animaux"
    ].freeze

    # The proposed aisles, then the household's own (those used, in alphabetical order).
    def self.for(used)
      own = used.compact.uniq.reject { |aisle| PROPOSED.include?(aisle) }.sort_by { |aisle| NameKey.call(aisle) }
      PROPOSED + own
    end

    # The position of an aisle in a list given by `for`; an article without aisle comes last.
    def self.rank(aisle, order)
      aisle.nil? ? order.size : (order.index(aisle) || order.size)
    end
  end
end
