module Ui
  # A framed part of a sheet, so that each subject stands apart: its title on a band of ink, its content on the frame,
  # its action at the foot. Without a title, the frame alone (a tab that holds a single subject).
  #
  #   render Ui::BlockComponent.new(title: "Analyse", id: "analysis", ink: :green, shade: 1) do |block|
  #     block.with_foot { link_to(…) }
  #     "…"
  #   end
  #
  # heading: :h2 on a sheet without tabs. wide: on the whole width of the sheet rather than on a column.
  class BlockComponent < ApplicationComponent
    renders_one :foot

    def initialize(ink:, shade: 0, title: nil, id: nil, heading: :h3, wide: false)
      @ink = Inks.fetch(ink)
      @shade = Inks.shade(shade, @ink)
      @title = title
      @id = id
      @heading = heading
      @wide = wide
    end

    private

    attr_reader :ink, :shade, :title, :id, :heading, :wide
  end
end
