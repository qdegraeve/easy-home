module Ui
  # Nothing to show yet: what is missing in big letters, one sentence, optionally an icon and an action (the block).
  class EmptyStateComponent < ApplicationComponent
    def initialize(text:, icon: nil, title: nil)
      @text = text
      @icon = icon
      @title = title
    end

    def call
      tag.div(class: "max-w-lg py-4") do
        safe_join([
          (render(IconComponent.new(@icon, size: 40, class: "mb-2 block")) if @icon),
          (tag.p(@title, class: "text-3xl font-extrabold tracking-tight") if @title),
          tag.p(@text, class: "mt-1 text-muted"),
          (tag.div(content, class: "mt-4") if content?)
        ].compact)
      end
    end
  end
end
