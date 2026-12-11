module Ui
  # A choice of a form in a pill, filled once chosen: the block is its radio or its checkbox (class "sr-only"), then its
  # text. shape: :pill, :round for one letter (a day of the week), :segment among the parts of a bar.
  #
  #   render(Ui::ChoiceComponent.new) { form.radio_button(:kind, "once", class: "sr-only") + "Une fois" }
  class ChoiceComponent < ApplicationComponent
    BASE = "inline-flex min-h-11 cursor-pointer items-center justify-center gap-2 rounded-full font-extrabold " \
           "has-[:checked]:bg-ink has-[:checked]:text-paper has-[:focus-visible]:outline-3 " \
           "has-[:focus-visible]:outline-offset-2 has-[:focus-visible]:outline-ink".freeze
    SHAPES = { pill: "bg-subtle px-4", round: "size-11 bg-subtle", segment: "flex-1 px-4" }.freeze

    def initialize(shape: :pill)
      @shape_class = SHAPES.fetch(shape)
    end

    def call
      tag.label(content, class: class_names(BASE, @shape_class))
    end
  end
end
