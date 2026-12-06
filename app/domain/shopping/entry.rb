module Shopping
  # What is typed in the field of the list: a name, with an optional quantity in front or at the end. A count
  # ("3 avocats", "lait x2"), or an amount with its unit, attached or not, with or without "de" ("500g de riz",
  # "1 l d'eau", "2 paquets de pâtes", "riz 500 g"). The amount keeps its unit, spaced: "500 g". Anything else is the
  # name ("7up", "1000 bornes").
  class Entry
    NUMBER = /\d{1,4}(?:[.,]\d{1,2})?/
    # Sent with the list for the autocomplete (shopping_search.js): the only list. French words, like "de" and "d'"
    # below: another language needs its own (docs/conception/liste-de-courses.md, "Langue").
    UNITS = [
      "kg", "g", "mg", "l", "cl", "dl", "ml", "kilo", "kilos", "gramme", "grammes", "litre", "litres",
      "boîte", "boîtes", "boite", "boites", "paquet", "paquets", "pack", "packs", "bouteille", "bouteilles",
      "sachet", "sachets", "pot", "pots", "tranche", "tranches", "botte", "bottes", "barquette", "barquettes",
      "douzaine", "douzaines", "rouleau", "rouleaux", "pièce", "pièces"
    ].freeze
    UNIT = /(?:#{UNITS.sort_by { -_1.length }.join("|")})(?=\s|\z)/i
    AMOUNT = /(?<number>#{NUMBER})\s*(?<unit>#{UNIT})/
    # "500g de riz", "2 paquets de pâtes", "1 l d'eau".
    LEADING_AMOUNT = /\A#{AMOUNT}\s*(?:de\s+|d['’]\s*)?(?<name>\S.*)\z/i
    # "3 avocats": a bare count, 3 digits at most ("1000 bornes" is a name); "500 g" alone is not an article "G".
    LEADING_COUNT = /\A(?<number>\d{1,3})\s+(?!#{UNIT}\z)(?<name>\S.*)\z/i
    # "riz 500 g", "lait x2".
    TRAILING_AMOUNT = /\A(?<name>.*\S)\s+#{AMOUNT}\z/i
    TRAILING_COUNT = /\A(?<name>.*\S)\s+[x×]\s?(?<number>\d{1,3})\z/i

    attr_reader :name, :quantity

    def self.parse(text)
      text = text.to_s.squish
      match = [ LEADING_AMOUNT, TRAILING_AMOUNT, LEADING_COUNT, TRAILING_COUNT ].lazy.filter_map do |pattern|
        pattern.match(text)
      end.first
      return new(text, nil) unless match

      unit = match.names.include?("unit") ? match[:unit] : nil
      new(match[:name], [ match[:number], unit ].compact.join(" "))
    end

    def initialize(name, quantity)
      @name = name.upcase_first
      @quantity = quantity
    end

    def key
      NameKey.call(name)
    end
  end
end
