module Ui
  # The small square at the start of a row: a drawing on its ink, or a photo.
  #
  #   render Ui::TileComponent.new(ink: :green, text: "Arroser le ficus")
  #   render(Ui::TileComponent.new(ink: :green, name: :leaf)) { |tile| tile.with_photo { image_tag(…) } }
  class TileComponent < ApplicationComponent
    renders_one :photo

    BASE = "grid size-12 shrink-0 place-items-center overflow-hidden border-2 border-(--ink-edge) " \
           "bg-(--ink-background) [&>img]:size-full [&>img]:object-cover".freeze

    def initialize(ink:, **drawing)
      @ink = Inks.fetch(ink)
      @drawing = drawing
    end

    def call
      drawing = render(DrawingComponent.new(**@drawing, class: "size-9")) unless photo
      tag.span(photo || drawing, class: BASE, data: { ink: @ink, tile: true })
    end
  end
end
