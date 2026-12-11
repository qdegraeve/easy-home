module Ui
  # An action everybody knows by its icon (edit, delete, favorite…): no text on the screen, but always a name, read by
  # screen readers and shown on hover. 48 px, whatever the size of the icon.
  #
  #   render Ui::IconButtonComponent.new(icon: :pencil, label: t(".edit"), href: edit_plant_path(plant))
  #
  # variant: :plain in a row, :outline for the main action of a row (done), :floating on a photo or a poster.
  # selected: the icon is filled (the favorite photo),
  # and the label has to say so too.
  class IconButtonComponent < ApplicationComponent
    BASE = "grid size-12 shrink-0 place-items-center rounded-full active:opacity-80 disabled:opacity-50".freeze
    VARIANTS = {
      plain: "text-ink hover:bg-subtle",
      outline: "border-[3px] border-current text-ink hover:bg-ink hover:text-paper active:bg-ink active:text-paper " \
               "disabled:bg-ink disabled:text-paper",
      floating: "bg-paper text-ink ring-2 ring-ink hover:bg-subtle"
    }.freeze

    def initialize(icon:, label:, variant: :plain, selected: false, **clickable)
      raise ArgumentError, "The icon #{icon.inspect} needs a label" if label.blank?

      @icon = icon
      @label = label
      @variant_class = VARIANTS.fetch(variant)
      @selected = selected
      @clickable = clickable
    end

    def call
      render(ClickableComponent.new(own: attributes, **@clickable)) do
        render(IconComponent.new(@icon, size: 24, class: class_names("fill-current": @selected)))
      end
    end

    private

    def attributes
      { class: class_names(BASE, @variant_class), title: @label, aria: { label: @label } }
    end
  end
end
