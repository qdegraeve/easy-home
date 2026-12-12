module Ui
  # A sheet with the list it comes from beside it, on a computer (a phone shows the sheet alone); Escape leads back to
  # the list (up_url).
  #
  #   render Ui::SplitComponent.new(up_url: plants_path) do |split|
  #     split.with_aside { render("plants/column", …) }
  #     … the sheet …
  #   end
  class SplitComponent < ApplicationComponent
    renders_one :aside

    def initialize(up_url:)
      @up_url = up_url
    end

    private

    attr_reader :up_url
  end
end
