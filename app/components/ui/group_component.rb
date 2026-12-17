module Ui
  # A titled group of rows, separated by lines.
  #
  #   render Ui::GroupComponent.new(title: "Journal", id: "journal") do |group|
  #     group.with_row { "…" }
  #   end
  #
  # Without rows, the block content is shown instead (an empty state). heading: :h3 for a group inside another. list:
  # the attributes of the list of rows (a Stimulus target).
  class GroupComponent < ApplicationComponent
    renders_many :rows

    HEADINGS = { h2: "mb-1 text-2xl font-extrabold tracking-tight", h3: "mb-1 text-xl font-extrabold" }.freeze

    def initialize(title: nil, id: nil, icon: nil, icon_class: "text-muted", heading: :h2, list: {})
      @title = title
      @list = list
      @id = id
      @icon = icon
      @icon_class = icon_class
      @heading = heading
    end

    private

    attr_reader :title, :id, :icon, :icon_class, :heading, :list
  end
end
