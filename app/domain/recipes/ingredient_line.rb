module Recipes
  # One ingredient of a recipe, read from the line as it was typed ("400 g de riz", "4 gousses d'ail", "1/2 citron",
  # "sel, poivre"): a quantity, a known unit, the name (ADR 0031, docs/conception/cuisine.md, § 4). The text is kept
  # as typed; this object only reads it, and recomputes the quantity for another number of people (#scaled).
  #
  # A line is scalable when it starts with a quantity and has a name after it:
  # - the quantity: "2", "1,5", "1.5", "1/2", "½", "1 1/2", "1½", glued to the unit or not ("400g");
  # - "un" or "une" counts as 1 only before a unit ("une pincée de sel", "un verre de lait"): "un peu de crème" and
  #   "une courgette" are read as text, shown as typed;
  # - a range ("2 à 3", "2-3", "2 ou 3") is not scalable either: which end to multiply is a choice, so it is shown as
  #   typed. The same goes for a number glued to something that is not a unit ("7-up", "3avocats");
  # - the unit must be followed by a space or the end of the line, so that it never eats the start of a word
  #   ("2 litchis" is not 2 liters, "4 gousses d'ail" is 4 cloves of "ail").
  class IngredientLine
    Unit = Data.define(:key, :singular, :plural, :aliases)

    UNITS = [
      Unit.new("g", "g", "g", [ "g", "g.", "gr", "gr.", "gramme", "grammes" ]),
      Unit.new("kg", "kg", "kg", [ "kg", "kg.", "kilo", "kilos" ]),
      Unit.new("mg", "mg", "mg", [ "mg", "mg." ]),
      Unit.new("ml", "ml", "ml", [ "ml", "ml." ]),
      Unit.new("cl", "cl", "cl", [ "cl", "cl." ]),
      Unit.new("dl", "dl", "dl", [ "dl", "dl." ]),
      Unit.new("l", "l", "l", [ "l", "l.", "litre", "litres" ]),
      Unit.new(
        "coffee_spoon",
        "c. à café",
        "c. à café",
        [
          "c. à café", "c. à c.", "c. à c", "c à café", "c à c", "cc", "c.c.", "cuillère à café", "cuillères à café",
          "cuillere à café", "cuilleres à café", "cuillère à cafe", "cuillères à cafe"
        ]
      ),
      Unit.new(
        "soup_spoon",
        "c. à soupe",
        "c. à soupe",
        [
          "c. à soupe", "c. à s.", "c. à s", "c à soupe", "c à s", "cs", "c.s.", "cuillère à soupe",
          "cuillères à soupe", "cuillere à soupe", "cuilleres à soupe"
        ]
      ),
      Unit.new("spoon", "cuillère", "cuillères", [ "cuillère", "cuillères", "cuillere", "cuilleres" ]),
      Unit.new("pinch", "pincée", "pincées", [ "pincée", "pincées", "pincee", "pincees" ]),
      Unit.new("clove", "gousse", "gousses", [ "gousse", "gousses" ]),
      Unit.new("sachet", "sachet", "sachets", [ "sachet", "sachets" ]),
      Unit.new("sprig", "branche", "branches", [ "branche", "branches" ]),
      Unit.new("bunch", "bouquet", "bouquets", [ "bouquet", "bouquets" ]),
      Unit.new("slice", "tranche", "tranches", [ "tranche", "tranches" ]),
      Unit.new("tin", "boîte", "boîtes", [ "boîte", "boîtes", "boite", "boites" ]),
      Unit.new("glass", "verre", "verres", [ "verre", "verres" ]),
      Unit.new("cup", "tasse", "tasses", [ "tasse", "tasses" ]),
      Unit.new("stalk", "brin", "brins", [ "brin", "brins" ]),
      Unit.new("leaf", "feuille", "feuilles", [ "feuille", "feuilles" ])
    ].freeze

    UNIT_BY_KEY = UNITS.to_h { |unit| [ unit.key, unit ] }.freeze
    # Every spelling with its unit, the longest first: "c. à c." before "c.", "cl" before "c".
    SPELLINGS = UNITS
      .flat_map { |unit| unit.aliases.map { |spelling| [ spelling, unit ] } }
      .sort_by { |spelling, _unit| -spelling.length }
      .freeze

    # Measures: a kilo is read as 1 000 g, a liter as 1 000 ml, then shown in the biggest unit that fits.
    BASE_OF = { "kg" => [ "g", 1_000 ], "l" => [ "ml", 1_000 ] }.freeze
    BIGGER_THAN = { "g" => [ "kg", 1_000 ], "ml" => [ "l", 1_000 ], "cl" => [ "l", 100 ] }.freeze
    MEASURES = [ "g", "mg", "ml", "cl", "dl" ].freeze

    UNICODE_FRACTIONS = {
      "½" => Rational(1, 2), "¼" => Rational(1, 4), "¾" => Rational(3, 4), "⅓" => Rational(1, 3),
      "⅔" => Rational(2, 3)
    }.freeze
    WHOLE_AND_UNICODE_FRACTION = /\A(\d+)\s*([½¼¾⅓⅔])/
    WHOLE_AND_FRACTION = %r{\A(\d+)\s+(\d+)/(\d+)}
    FRACTION = %r{\A(\d+)/(\d+)}
    UNICODE_FRACTION = /\A([½¼¾⅓⅔])/
    DECIMAL = /\A(\d+(?:[.,]\d+)?)/
    ONE = /\A(?:un|une)\s+/i
    RANGE = /\A\s*(?:à|-|–|—|ou)\s*\d/i
    CONNECTOR = /\A(?:(de)(?:\s+|\z)|(d)['’]\s*)/i

    # What #scaled gives: the quantity to show (nil for a line left as typed), the name with its "de" or "d'" kept as
    # typed, and whether the number shown is not the exact one ("arrondi").
    Scaled = Data.define(:quantity_text, :connector, :name, :rounded) do
      def rounded?
        rounded
      end

      def label
        "#{connector}#{name}"
      end

      def to_s
        [ quantity_text, label ].compact.join(" ")
      end
    end

    attr_reader :text, :quantity, :unit, :name

    # The line as typed (blanks squeezed).
    def self.parse(text)
      text = text.to_s.squish
      reading = read(text)
      return new(text:) unless reading

      new(text:, **reading)
    end

    def self.read(text)
      quantity, rest = read_quantity(text)
      return unless quantity&.positive?
      return if RANGE.match?(rest)

      glued = !rest.empty? && !rest.start_with?(" ")
      unit, rest = read_unit(rest)
      return if unit.nil? && glued
      return if RANGE.match?(rest)

      connector, name = read_connector(rest.lstrip, unit)
      return if name.empty?

      { quantity:, unit:, connector:, name: }
    end

    # [quantity, what follows it], or nil.
    def self.read_quantity(text)
      one = ONE.match(text)
      if one
        return unless read_unit(one.post_match).first

        return [ Rational(1), " #{one.post_match}" ]
      end

      if (match = WHOLE_AND_UNICODE_FRACTION.match(text))
        [ match[1].to_i + UNICODE_FRACTIONS.fetch(match[2]), match.post_match ]
      elsif (match = WHOLE_AND_FRACTION.match(text))
        return if match[3].to_i.zero?

        [ match[1].to_i + Rational(match[2].to_i, match[3].to_i), match.post_match ]
      elsif (match = FRACTION.match(text))
        return if match[2].to_i.zero?

        [ Rational(match[1].to_i, match[2].to_i), match.post_match ]
      elsif (match = UNICODE_FRACTION.match(text))
        [ UNICODE_FRACTIONS.fetch(match[1]), match.post_match ]
      elsif (match = DECIMAL.match(text))
        [ Rational(match[1].tr(",", ".")), match.post_match ]
      end
    end

    # [unit, what follows it, blanks removed]; no unit: [nil, the text given].
    def self.read_unit(text)
      stripped = text.lstrip
      SPELLINGS.each do |spelling, unit|
        next unless stripped[0, spelling.length].to_s.downcase == spelling

        after = stripped[spelling.length..]
        return [ unit, after.lstrip ] if after.empty? || after.start_with?(" ")
      end

      [ nil, text ]
    end

    def self.read_connector(rest, unit)
      return [ "", rest ] unless unit

      match = CONNECTOR.match(rest)
      return [ "", rest ] unless match

      [ match[1] ? "de " : "d'", match.post_match ]
    end

    private_class_method :read, :read_quantity, :read_unit, :read_connector

    def initialize(text:, quantity: nil, unit: nil, connector: "", name: nil)
      @text = text
      @quantity = quantity
      @unit = unit
      @connector = connector
      @name = name || text
    end

    def scalable?
      !quantity.nil?
    end

    # The article this ingredient is on a shopping list: same key as an article of the list of the household.
    def key
      Shopping::NameKey.call(name)
    end

    # The line for `ratio` times the quantities (a Rational: people wanted / people of the recipe).
    def scaled(ratio)
      return Scaled.new(nil, "", text, false) unless scalable?

      exact = quantity * ratio
      value, unit_key, rounded = MEASURES.include?(base_unit_key) ? scale_measure(exact) : scale_count(exact)
      Scaled.new(quantity_text(value, unit_key), @connector, name, rounded)
    end

    private

    def base_unit_key
      unit ? BASE_OF.fetch(unit.key, [ unit.key ]).first : nil
    end

    # Weights and volumes: to the unit, to 5 from 50, then the bigger unit from 1 000 (1 000 g, 1 000 ml, 100 cl).
    def scale_measure(exact)
      base_key, factor = BASE_OF.fetch(unit.key, [ unit.key, 1 ])
      amount = exact * factor
      shown = round_measure(amount)
      bigger_key, bigger_factor = BIGGER_THAN[base_key]
      return [ shown, base_key, shown != amount ] unless bigger_key && shown >= bigger_factor

      bigger = (amount / bigger_factor).round(1)
      [ bigger, bigger_key, bigger * bigger_factor != amount ]
    end

    def round_measure(amount)
      return [ amount.round, 1 ].max if amount < 50

      (amount / 5).round * 5
    end

    # Pieces, spoons, pinches, cloves…: to the half up to 3 (never under a half), to the unit above.
    def scale_count(exact)
      shown = exact > 3 ? Rational(exact.round) : [ Rational((exact * 2).round, 2), Rational(1, 2) ].max
      [ shown, unit&.key, shown != exact ]
    end

    # "1,5 gousse", "2 gousses", "1,3 kg", "3": the unit agrees with the number (singular up to 1).
    def quantity_text(value, unit_key)
      number = format_number(value)
      return number unless unit_key

      shown_unit = UNIT_BY_KEY.fetch(unit_key)
      "#{number} #{value > 1 ? shown_unit.plural : shown_unit.singular}"
    end

    # French decimal comma, one decimal at most, none when round: 3, 1,5, 1,3.
    def format_number(value)
      tenths = (value * 10).round
      whole, tenth = tenths.divmod(10)
      tenth.zero? ? whole.to_s : "#{whole},#{tenth}"
    end
  end
end
