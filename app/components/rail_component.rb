# The sections of the app beside the page, on a computer: the wall, then each section, Réglages at the bottom. A phone
# goes through the wall instead (the button of the banner).
class RailComponent < ApplicationComponent
  def initialize(sections:, current:)
    @sections = sections
    @current = current
  end

  private

  attr_reader :sections, :current

  # "page" on the page of the section itself, "true" on one inside it (a plant).
  def aria_current(section)
    return unless section == current

    helpers.current_page?(helpers.section_path(section)) ? "page" : "true"
  end
end
