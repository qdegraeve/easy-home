module Drawings
  # The pattern of a text that has no drawing: cut-out shapes in two inks, drawn from the text alone, so that the same
  # task always looks the same, on every device. Gives [[CSS class, SVG path], ...] on a 200 × 200 square.
  class Pattern
    INKS = [ "ink-a", "ink-b" ].freeze

    def initialize(text)
      @seed = Zlib.crc32(text.strip.downcase)
    end

    def paths
      case seed % 4
      when 0 then rings
      when 1 then quarters
      when 2 then waves
      else steps
      end
    end

    private

    attr_reader :seed

    def rings
      [ 92, 66, 40, 16 ].each_with_index.map { |radius, index| [ INKS[index % 2], disc(radius) ] }
    end

    # Nine quarters of a disc, each turned and inked by a bit of the seed.
    def quarters
      (0...9).map do |index|
        column, row = (index % 3) * 66, (index / 3) * 66
        turned = [
          "M#{column} #{row}h64a64 64 0 0 1-64 64z",
          "M#{column + 64} #{row}v64a64 64 0 0 1-64-64z",
          "M#{column + 64} #{row + 64}h-64a64 64 0 0 1 64-64z",
          "M#{column} #{row + 64}v-64a64 64 0 0 1 64 64z"
        ]
        [ INKS[seed[index + 5]], turned[(seed >> index) & 3] ]
      end
    end

    def waves
      lines = [ 50, 83, 116, 149 ].map { |top| [ "ink-line", "M16 #{top}q21-24 42 0t42 0 42 0 42 0" ] }
      [ [ "ink-a", disc(88) ], *lines ]
    end

    def steps
      (0...4).map { |index| [ INKS[index % 2], "M#{10 + index * 46} #{150 - index * 42}h42v#{40 + index * 42}h-42z" ] }
    end

    def disc(radius)
      "M#{100 - radius} 100a#{radius} #{radius} 0 1 0 #{2 * radius} 0a#{radius} #{radius} 0 1 0-#{2 * radius} 0z"
    end
  end
end
