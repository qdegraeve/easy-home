module Ui
  # A short label on a background, not to be tapped (a task in the agenda).
  #
  #   render(Ui::TagComponent.new(ink: :green)) { "Arroser le ficus" }
  #
  # state: :planned (in its ink), :probable (dashed), :late (red), :done (struck through).
  class TagComponent < ApplicationComponent
    BASE = "line-clamp-2 block border-2 px-2 py-1 text-[15px] leading-tight font-extrabold wrap-anywhere".freeze
    STATES = {
      planned: "border-(--ink-edge) bg-(--ink-background) text-(--ink-text)",
      probable: "border-dashed border-current text-ink",
      late: "border-danger bg-danger text-white",
      done: "border-transparent text-ink line-through"
    }.freeze

    def initialize(ink: :cream, state: :planned)
      @ink = Inks.fetch(ink)
      @state_class = STATES.fetch(state)
    end

    def call
      tag.span(content, class: class_names(BASE, @state_class), data: { ink: @ink })
    end
  end
end
