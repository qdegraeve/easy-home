module Ui
  # A drawing in the two colors of the ink it stands on: one of app/assets/images/drawings, given by its name or found
  # from a text ("Sortir la poubelle" draws a bin); a pattern computed from the text otherwise, always the same for
  # the same text. Decorative: the text next to it says the same.
  #
  #   render Ui::DrawingComponent.new(text: task.title, class: "size-8")
  #   render Ui::DrawingComponent.new(name: :pool)
  class DrawingComponent < ApplicationComponent
    DIRECTORY = Rails.root.join("app/assets/images/drawings")
    SHAPES = Dir[DIRECTORY.join("*.svg")].to_h do |path|
      [ File.basename(path, ".svg").to_sym, File.read(path)[%r{<svg[^>]*>(.*)</svg>}m, 1].strip.html_safe ]
    end.freeze

    def initialize(name: nil, text: nil, **attributes)
      raise ArgumentError, "A drawing needs a name or a text" if name.nil? && text.nil?

      @name = name || Drawings::Dictionary.find(text)
      @text = text
      @attributes = attributes
    end

    def call
      tag.svg(shape, viewBox: "0 0 200 200", "aria-hidden": "true", data: { drawing: @name || :pattern }, **@attributes)
    end

    private

    def shape
      return SHAPES.fetch(@name) { raise ArgumentError, "Unknown drawing #{@name.inspect}" } if @name

      safe_join(Drawings::Pattern.new(@text).paths.map { |css_class, path| tag.path(class: css_class, d: path) })
    end
  end
end
