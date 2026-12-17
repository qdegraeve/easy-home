module Ui
  # A row of any list: a tile, a title over a detail, then its actions on the right. The whole row leads to href, but
  # its actions.
  #
  #   render Ui::RowComponent.new(title: "Arroser", detail: "Ficus", href: plant_path(plant)) do |row|
  #     row.with_tile { render Ui::TileComponent.new(ink: :green, text: "Arroser") }
  #     row.with_action { render Ui::IconButtonComponent.new(icon: :check, label: t(".done")) }
  #   end
  #
  # The slots title_content and detail_content replace the texts when they hold more than a text; below is for what is
  # under the text rather than beside it, so that a narrow phone keeps the width of the title.
  class RowComponent < ApplicationComponent
    renders_one :tile
    renders_one :title_content
    renders_one :detail_content
    renders_one :below
    renders_many :actions

    # The link covers the row (after:inset-0): what can be tapped apart stays above it.
    ABOVE_LINK = "[&_:is(a,button,input,label)]:relative [&_:is(a,button,input,label)]:z-1".freeze

    # link_data: the data attributes of the link (a row that opens in the modal frame).
    def initialize(title: nil, detail: nil, href: nil, muted: false, link_data: {})
      @title = title
      @detail = detail
      @href = href
      @muted = muted
      @link_data = link_data
    end

    private

    attr_reader :title, :detail, :href, :muted, :link_data
  end
end
