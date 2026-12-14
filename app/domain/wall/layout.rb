module Wall
  # Lays the posters out on the wall, in their order, each taking the first place it fits; those next to a hole then
  # stretch into it, so that any number of posters fills the wall, without a hole. Where a hole stays (the last poster
  # settled beside the others, closing one off), the last poster goes on a row of its own under the others instead.
  #
  #   Wall::Layout.new(sizes: { today: [ 4, 3 ], agenda: [ 2, 2 ] }, columns: 8).places
  #   => { today: #<Place x=0 y=0 width=6 height=3>, ... }
  class Layout
    Place = Data.define(:x, :y, :width, :height) do
      def cells
        (y...(y + height)).to_a.product((x...(x + width)).to_a)
      end

      def bottom
        y + height
      end
    end

    def initialize(sizes:, columns:)
      @sizes = sizes
      @columns = columns
    end

    def places
      @places ||= begin
        placed = stretch(place_all)
        hole_free?(placed) ? placed : last_apart
      end
    end

    def rows
      places.values.map(&:bottom).max || 0
    end

    private

    attr_reader :sizes, :columns

    def hole_free?(placed)
      rows = placed.values.map(&:bottom).max || 0
      placed.values.sum { |place| place.width * place.height } == rows * columns
    end

    # The others first, stretched to fill the wall; the last one under them, on the whole width.
    def last_apart
      *others, (last_key, (_, height)) = sizes.to_a
      placed = stretch(place_all(others.to_h))
      rows = placed.values.map(&:bottom).max || 0
      placed.merge(last_key => Place.new(x: 0, y: rows, width: columns, height:))
    end

    def place_all(wanted = sizes)
      wanted.each_with_object({}) do |(key, (width, height)), placed|
        placed[key] = first_place(width, height, placed.values)
      end
    end

    def first_place(width, height, taken)
      (0..).each do |y|
        (0..(columns - width)).each do |x|
          place = Place.new(x:, y:, width:, height:)
          return place if free?(place, taken)
        end
      end
    end

    # From the last one: a hole goes to the poster that comes last rather than to the biggest one.
    def stretch(placed)
      rows = placed.values.map(&:bottom).max || 0
      placed.keys.reverse_each do |key|
        while (larger = larger_places(placed[key], rows).find { |place| free?(place, placed.except(key).values) })
          placed[key] = larger
        end
      end
      placed
    end

    # One column more on the right, then on the left, then one row more below.
    def larger_places(place, rows)
      [
        (place.with(width: place.width + 1) if place.x + place.width < columns),
        (place.with(x: place.x - 1, width: place.width + 1) if place.x.positive?),
        (place.with(height: place.height + 1) if place.bottom < rows)
      ].compact
    end

    def free?(place, taken)
      (place.cells & taken.flat_map(&:cells)).empty?
    end
  end
end
