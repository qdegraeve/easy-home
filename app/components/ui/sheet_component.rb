module Ui
  # The parts of a sheet: one at a time on a phone, under its tab (Ui::SheetHeadComponent); all of them on a computer, in
  # columns when the sheet is wide enough.
  #
  #   render Ui::SheetComponent.new do |sheet|
  #     sheet.with_part(title: "Soins", id: "care", ink: :yellow, current: true) { "…" }
  #   end
  class SheetComponent < ApplicationComponent
    renders_many :parts, "Part"

    def call
      tag.div(class: "@container") do
        tag.div(safe_join(parts), class: "lg:gap-10 lg:@min-[45rem]:columns-2")
      end
    end

    class Part < ApplicationComponent
      def initialize(title:, id:, ink:, current:)
        @title = title
        @id = id
        @ink = Inks.fetch(ink)
        @current = current
      end

      def call
        tag.section(
          safe_join([ heading, tag.div(content, class: "space-y-6") ]),
          aria: { labelledby: @id },
          class: class_names("lg:mb-10 lg:break-inside-avoid-column", "hidden lg:block": !@current)
        )
      end

      private

      # The tab already says it on a phone.
      def heading
        tag.h2(
          @title,
          id: @id,
          data: { ink: @ink },
          class: "max-lg:sr-only lg:mb-4 lg:border-t-8 lg:border-(--ink-background) lg:pt-2.5 lg:text-2xl"
        )
      end
    end
  end
end
