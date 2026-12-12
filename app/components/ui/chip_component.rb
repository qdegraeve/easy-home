module Ui
  # A choice among others, in a pill (a store, a view): the chosen one is filled.
  #
  #   render(Ui::ChipComponent.new(selected: true, href: shopping_items_path)) { t(".all") }
  class ChipComponent < ApplicationComponent
    BASE = "inline-flex min-h-11 shrink-0 items-center rounded-full px-4 text-[15px] font-extrabold".freeze

    def initialize(selected: false, **clickable)
      @selected = selected
      @clickable = clickable
    end

    def call
      render(ClickableComponent.new(own: attributes, **@clickable)) { content }
    end

    private

    # A link says which page is shown, a button whether it is pressed.
    def attributes
      link = @clickable[:href] && @clickable[:method].nil?
      state = link ? { current: ("page" if @selected) } : { pressed: @selected }
      { class: class_names(BASE, @selected ? "bg-ink text-paper" : "bg-subtle text-ink"), aria: state }
    end
  end
end
