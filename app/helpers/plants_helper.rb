module PlantsHelper
  # The square in front of a plant's row: its face (cover photo, or the latest), else the sprout tile. Decorative:
  # the name of the plant follows it.
  def plant_thumbnail(plant)
    face = plant.face
    return domain_tile(:sprout, :plants) unless face

    image_tag(
      face.image.variant(:thumb),
      alt: "",
      width: 40,
      height: 40,
      loading: "lazy",
      decoding: "async",
      class: "size-10 shrink-0 rounded-[14px] object-cover"
    )
  end
end
