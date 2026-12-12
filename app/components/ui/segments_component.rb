module Ui
  # The views of a section, one shown at a time (Aujourd'hui | Historique): as wide as a phone, its own size on a
  # computer.
  #
  #   render Ui::SegmentsComponent.new(label: "Vues des tâches") do |segments|
  #     segments.with_segment(text: "Historique", href: history_path, current: true)
  #   end
  class SegmentsComponent < ApplicationComponent
    renders_many :segments, "Segment"

    def initialize(label:)
      @label = label
    end

    def call
      tag.nav(
        safe_join(segments),
        aria: { label: @label },
        class: "flex rounded-full border-[2.5px] border-ink md:inline-flex"
      )
    end

    class Segment < ApplicationComponent
      def initialize(text:, href:, current: false, **attributes)
        @text = text
        @href = href
        @current = current
        @attributes = attributes
      end

      def call
        link_to(
          @text,
          @href,
          aria: { current: ("page" if @current) },
          class: class_names(
            "flex min-h-11 flex-1 items-center justify-center rounded-full px-5 font-extrabold",
            "bg-ink text-paper": @current
          ),
          **@attributes
        )
      end
    end
  end
end
