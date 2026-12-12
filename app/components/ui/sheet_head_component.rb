module Ui
  # The head of a sheet (a plant, an equipment, a task): its poster, with its photo or its drawing and its actions (edit,
  # delete) at the bottom right; then a bar, what to do now; then its tabs, whose open part is below
  # (Ui::SheetComponent). The way back stays in view while the page scrolls, with the title once its poster is gone.
  #
  #   render Ui::SheetHeadComponent.new(title: plant.name, ink: :green, back_url: plants_path, …) do |head|
  #     head.with_photo { link_to(…) { image_tag(…) } }
  #     head.with_action { render(Ui::IconButtonComponent.new(icon: :pencil, variant: :floating, …)) }
  #     head.with_bar { "…" }
  #     head.with_tab(label: "Soins", href: …, current: true)
  #   end
  class SheetHeadComponent < ApplicationComponent
    renders_one :photo
    renders_one :bar
    renders_many :actions
    renders_many :tabs, "Tab"

    # drawing: a drawing by its name; drawing_text: the one of a text (Ui::DrawingComponent). Shown without a photo.
    def initialize(title:, ink:, subtitle: nil, drawing: nil, drawing_text: nil, back_url: nil, back_label: nil,
                   tabs_label: nil)
      @title = title
      @ink = Inks.fetch(ink)
      @subtitle = subtitle
      @drawing = { name: drawing, text: drawing_text }.compact
      @back_url = back_url
      @back_label = back_label
      @tabs_label = tabs_label
    end

    private

    attr_reader :title, :ink, :subtitle, :drawing, :back_url, :back_label, :tabs_label

    # A divider of a binder: the one opened is the highest. A plain link, replacing the page in the history: "back"
    # leaves the sheet, not the tab.
    class Tab < ApplicationComponent
      def initialize(label:, href:, ink:, shade: 0, current: false, count: 0)
        @label = label
        @href = href
        @ink = Inks.fetch(ink)
        @shade = Inks.shade(shade, @ink)
        @current = current
        @count = count
      end

      def call
        link_to(
          @href,
          aria: { current: ("page" if @current) },
          data: { ink: @ink, shade: (@shade if @shade.positive?), turbo_action: "replace" },
          class: class_names(
            "flex flex-1 items-center justify-center gap-1 bg-(--ink-background) px-1 font-extrabold " \
            "lg:min-w-40 lg:flex-none lg:px-6 text-(--ink-text) active:bg-(--ink-background)",
            @current ? "h-14 border-2 border-b-0 border-(--ink-edge) text-lg tracking-tight" : "h-12 text-base"
          )
        ) { safe_join([ @label, (tag.span(@count, class: "text-[13px]") if @count.positive?) ].compact, " ") }
      end
    end
  end
end
