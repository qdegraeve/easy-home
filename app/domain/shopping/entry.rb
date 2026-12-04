module Shopping
  # What is typed in the field of the list: a name, with an optional count in front or "x2" at the end
  # ("3 avocats", "lait x2"). Any other quantity ("500 g") is set in the sheet of the article.
  class Entry
    # Not a unit: "500 g farine" stays as typed.
    LEADING_COUNT = /\A(?<quantity>\d{1,3})\s+(?!(?:k?g|mg|[cdm]?l)\b)(?<name>\S.*)\z/i
    TRAILING_COUNT = /\A(?<name>.*\S)\s+[x×]\s?(?<quantity>\d{1,3})\z/i

    attr_reader :name, :quantity

    def self.parse(text)
      text = text.to_s.squish
      match = LEADING_COUNT.match(text) || TRAILING_COUNT.match(text)
      match ? new(match[:name], match[:quantity]) : new(text, nil)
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
