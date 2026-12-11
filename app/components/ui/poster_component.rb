module Ui
  # A poster: an ink, a drawing, a text, all of it leading to href. What can be tapped apart goes in the actions, above
  # the link. The drawing takes the place given by drawing_class.
  #
  #   render(Ui::PosterComponent.new(ink: :green, drawing: :monstera, href: plants_path, label: "Plantes")) { "…" }
  class PosterComponent < ApplicationComponent
    renders_one :actions

    def initialize(ink:, drawing: nil, drawing_text: nil, drawing_class: "right-0 bottom-0 w-32", href: nil, label: nil,
                   class: nil, **attributes)
      @ink = Inks.fetch(ink)
      @drawing = { name: drawing, text: drawing_text }.compact
      @drawing_class = drawing_class
      @href = href
      @label = label
      @css_class = binding.local_variable_get(:class)
      @attributes = attributes
    end

    private

    attr_reader :ink, :drawing, :drawing_class, :href, :label, :css_class, :attributes
  end
end
