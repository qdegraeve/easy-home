module Ui
  # The nine squares leading to the wall (banner, rail).
  class WallMarkComponent < ApplicationComponent
    COLORS = [
      "#ffe100", "#ff7cc4", "#35c781",
      "#ff7cc4", "#ffe100", "#ff7cc4",
      "#35c781", "#ff7cc4", "#ffe100"
    ].freeze

    def initialize(**attributes)
      @attributes = attributes
    end

    def call
      squares = COLORS.each_with_index.map do |fill, index|
        tag.rect(x: (index % 3) * 13, y: (index / 3) * 13, width: 9, height: 9, fill:)
      end
      tag.svg(safe_join(squares), viewBox: "0 0 35 35", "aria-hidden": "true", **@attributes)
    end
  end
end
