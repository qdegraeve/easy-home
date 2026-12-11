module Ui
  # What can be tapped, without any look of its own: a link (href), a form of one button (href and method), or a plain
  # button. The other attributes go to the link or the button. Dressed by Ui::ButtonComponent and the like, so that
  # none of them has to choose its tag.
  class ClickableComponent < ApplicationComponent
    def initialize(href: nil, method: nil, **attributes)
      @href = href
      @http_method = method
      @attributes = attributes
    end

    def call
      return button_to(href, method: http_method, **attributes) { content } if href && http_method
      return link_to(content, href, **attributes) if href

      button_tag(content, type: "button", **attributes)
    end

    private

    attr_reader :href, :http_method, :attributes
  end
end
