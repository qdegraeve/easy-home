module Ui
  # The inks of the posters: each one sets a background, a text and the two colors of a drawing, by day and by night
  # (data-ink, application.tailwind.css). Red is not an ink: it is kept for what is late or dangerous.
  module Inks
    NAMES = [ :yellow, :blue, :pink, :green, :orange, :cream, :sky, :lilac, :navy ].freeze

    def self.fetch(name)
      raise ArgumentError, "Unknown ink #{name.inspect} (#{NAMES.join(', ')})" unless NAMES.include?(name)

      name
    end

    # The parts of a sheet take its ink, lighter from one to the next (data-shade): 0 is the ink itself.
    SHADES = (0..3)

    def self.shade(value)
      raise ArgumentError, "Unknown shade #{value.inspect} (#{SHADES})" unless SHADES.cover?(value)

      value
    end
  end
end
