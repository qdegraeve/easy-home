module Ui
  # A row of any list: a tile, a title over a detail (one touch target leading to href), then its actions on the right.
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

    def initialize(title: nil, detail: nil, href: nil, muted: false)
      @title = title
      @detail = detail
      @href = href
      @muted = muted
    end

    private

    attr_reader :title, :detail, :href, :muted
  end
end
