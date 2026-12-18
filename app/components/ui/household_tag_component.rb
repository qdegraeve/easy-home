module Ui
  # The name of a household on an element of the community (a recipe), once the account has several: light for the
  # active household, dark for another one (ADR 0033).
  #
  #   render(Ui::HouseholdTagComponent.new(name: "Chez Paul", active: false))
  class HouseholdTagComponent < ApplicationComponent
    BASE = "inline-block max-w-full truncate border-2 border-ink px-1.5 align-top text-sm leading-snug " \
           "font-extrabold".freeze

    def initialize(name:, active:)
      @name = name
      @active = active
    end

    def call
      tag.span(@name, class: class_names(BASE, "bg-sheet": @active, "bg-ink text-paper": !@active))
    end
  end
end
