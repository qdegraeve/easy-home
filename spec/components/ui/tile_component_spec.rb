require "rails_helper"

RSpec.describe Ui::TileComponent, type: :component do
  it "draws what the text says" do
    render_inline(described_class.new(ink: :lilac, text: "Sortir la poubelle jaune"))

    expect(page).to have_css("[data-ink=lilac] svg[data-drawing=bin]", visible: :all)
  end

  it "shows the photo rather than the drawing, when there is one" do
    render_inline(described_class.new(ink: :green, name: :leaf)) do |tile|
      tile.with_photo { '<img src="/icon.png" alt="">'.html_safe }
    end

    expect(page).to have_css("img[src='/icon.png']")
    expect(page).to have_no_css("svg", visible: :all)
  end
end
