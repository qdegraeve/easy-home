module Ui
  # A dot that stands for a Ui::TagComponent where there is no room for its text (a day of the month, on a phone): the
  # same inks and states.
  #
  #   render Ui::MarkComponent.new(ink: :green, state: :probable)
  class MarkComponent < ApplicationComponent
    STATES = {
      planned: "size-3 bg-(--ink-background) ring-1 ring-ink",
      probable: "size-3 border-2 border-dashed border-ink",
      late: "size-3 bg-danger",
      done: "m-0.5 size-2 rounded-full bg-ink"
    }.freeze

    def initialize(ink: :cream, state: :planned)
      @ink = Inks.fetch(ink)
      @state_class = STATES.fetch(state)
    end

    def call
      tag.span(class: @state_class, data: { ink: @ink })
    end
  end
end
