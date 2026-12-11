module PlantsHelper
  # The square in front of a plant's row: its face (cover photo, or the latest), else a drawing. Decorative:
  # the name of the plant follows it.
  def plant_thumbnail(plant)
    face = plant.face

    render(Ui::TileComponent.new(ink: :green, name: :monstera)) do |tile|
      next unless face

      tile.with_photo do
        image_tag(
          face.image.variant(:thumb),
          alt: plant.name,
          width: 48,
          height: 48,
          loading: "lazy",
          decoding: "async",
          "aria-hidden": "true"
        )
      end
    end
  end
end
