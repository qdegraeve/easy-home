module Ui
  # The inks of the posters: each one sets a background, a text and the two colors of a drawing, by day and by night
  # (data-ink, application.tailwind.css). Red is not an ink: it is kept for what is late or dangerous.
  module Inks
    NAMES = [ :yellow, :blue, :pink, :green, :orange, :cream, :sky, :lilac, :navy ].freeze

    def self.fetch(name)
      raise ArgumentError, "Unknown ink #{name.inspect} (#{NAMES.join(', ')})" unless NAMES.include?(name)

      name
    end
  end
end
