module Ui
  # What can be tapped, without any look of its own: a link (href), a form of one button (href and method), or a plain
  # button. The other attributes go to the link or the button. Dressed by Ui::ButtonComponent and the like, so that
  # none of them has to choose its tag: own is what the brick sets, and the attributes of the page add to it without ever
  # replacing it (its look, its name, its state).
  class ClickableComponent < ApplicationComponent
    def initialize(own: {}, href: nil, method: nil, **attributes)
      raise ArgumentError, "A link cannot be disabled" if href && method.nil? && attributes[:disabled]

      @href = href
      @http_method = method
      @attributes = attributes.merge(
        own,
        class: class_names(own[:class], attributes[:class]),
        aria: attributes.fetch(:aria, {}).merge(own.fetch(:aria, {}))
      )
    end

    def call
      return button_to(href, method: http_method, **attributes) { content } if href && http_method
      return link_to(content, href, **attributes) if href

      button_tag(content, type: "button", name: nil, **attributes)
    end

    private

    attr_reader :href, :http_method, :attributes
  end
end
