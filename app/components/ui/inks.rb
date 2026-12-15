module Ui
  # The inks of the posters: each one sets a background, a text and the two colors of a drawing, by day and by night
  # (data-ink, application.tailwind.css). Red is not an ink: it is kept for what is late or dangerous.
  module Inks
    NAMES = [ :yellow, :blue, :pink, :green, :orange, :coral, :cream, :sky, :lilac, :navy ].freeze

    def self.fetch(name)
      raise ArgumentError, "Unknown ink #{name.inspect} (#{NAMES.join(', ')})" unless NAMES.include?(name)

      name
    end

    # The parts of a sheet take its ink, lighter from one to the next (data-shade): 0 is the ink itself. Lighter is
    # towards the paper: only for an ink whose text is dark, the light text of the others would no longer be read.
    SHADES = (0..3)
    LIGHT_TEXT = [ :blue, :navy ].freeze

    def self.shade(value, ink)
      raise ArgumentError, "Unknown shade #{value.inspect} (#{SHADES})" unless SHADES.cover?(value)
      if value.positive? && LIGHT_TEXT.include?(ink)
        raise ArgumentError, "No shade of #{ink.inspect}, whose text is light"
      end

      value
    end
  end
end
