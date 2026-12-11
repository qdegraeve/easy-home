# Maison in columns on a computer, like the column view of the Finder: Maison, then a list beside it, then a sheet
# beside the list (Maison steps out, the breadcrumb leads back). Each page is still a page of its own, with its own
# address: on a phone and in the Android app, only its content is shown, as before.
#
#   render HouseColumnsComponent.new(depth: 1, crumbs: [ [ "Maison", house_path ] ], current: "Plantes") do |columns|
#     columns.with_aside { render "house/inventory", ... }
#     ... the list ...
#   end
#
# depth: 0 for Maison, 1 for a list, 2 for a sheet. Moving from one to another is animated with the View Transitions
# of Turbo (house_columns_controller.js and application.tailwind.css), named after the role of each column.
class HouseColumnsComponent < ApplicationComponent
  renders_one :aside

  # The class naming each column for the transitions (written out: Tailwind reads the classes in the source).
  HUB = "lg:[view-transition-name:house-hub]".freeze
  LIST = "lg:[view-transition-name:house-list]".freeze
  SHEET = "lg:[view-transition-name:house-sheet]".freeze
  COLUMNS = { 0 => [ nil, HUB ], 1 => [ HUB, LIST ], 2 => [ LIST, SHEET ] }.freeze
  ASIDE_WIDTHS = { 1 => "w-80", 2 => "w-84" }.freeze

  def initialize(depth:, crumbs: [], current: nil)
    @depth = depth
    @crumbs = crumbs
    @current = current
  end

  def before_render
    # The transitions are a computer's: the Android app moves between its screens natively.
    helpers.content_for(:head, tag.meta(name: "view-transition", content: "same-origin")) unless native_app?
    # The columns fill the window below the breadcrumb, each scrolling on its own.
    helpers.content_for(:columns, "true") if depth.positive?
  end

  private

  attr_reader :depth, :crumbs, :current

  def native_app?
    helpers.hotwire_native_app?
  end

  def aside_class
    [ "hidden shrink-0 overflow-y-auto border-r border-line bg-paper px-4 py-5 lg:block", ASIDE_WIDTHS.fetch(depth),
      COLUMNS.fetch(depth).first ]
  end

  def main_class
    [ "min-w-0 lg:flex-1 lg:overflow-y-auto lg:bg-paper lg:px-8 lg:py-6", COLUMNS.fetch(depth).last ]
  end

  # The level above: the last link of the breadcrumb (Escape and the arrow lead to it).
  def up_url
    crumbs.last&.last
  end

  def controller_data
    {
      controller: "house-columns",
      action: "turbo:before-render@document->house-columns#prepare keydown.esc@window->house-columns#up",
      "house-columns-depth-value": depth,
      "house-columns-key-value": request.path,
      "house-columns-up-url-value": up_url
    }
  end
end
