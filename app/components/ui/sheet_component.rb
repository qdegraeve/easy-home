module Ui
  # The part of a sheet under its open tab (Ui::SheetHeadComponent): its blocks (Ui::BlockComponent), one under the
  # other on a phone, side by side when there is room.
  #
  #   render(Ui::SheetComponent.new(title: "Soins", id: "care")) { … }
  class SheetComponent < ApplicationComponent
    def initialize(title:, id:)
      @title = title
      @id = id
    end

    # The tab already shows the title.
    def call
      tag.section(aria: { labelledby: @id }, class: "@container") do
        safe_join([
          tag.h2(@title, id: @id, class: "sr-only"),
          tag.div(content, class: "grid grid-cols-1 items-start gap-5 @min-[45rem]:grid-cols-2")
        ])
      end
    end
  end
end
