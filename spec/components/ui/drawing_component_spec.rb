require "rails_helper"

RSpec.describe Ui::DrawingComponent, type: :component do
  it "draws a pattern for a text without a drawing" do
    render_inline(described_class.new(text: "Rendre la perceuse", class: "size-8"))

    expect(page).to have_css("svg.size-8[data-drawing=pattern][aria-hidden=true] path", visible: :all)
  end

  it "refuses a drawing that does not exist, or nothing to draw" do
    expect { render_inline(described_class.new(name: :unicorn)) }.to raise_error(ArgumentError, /Unknown drawing/)
    expect { described_class.new }.to raise_error(ArgumentError, /a name or a text/)
  end

  it "has a file for each drawing of the dictionary" do
    expect(Drawings::Dictionary::WORDS.keys - described_class::SHAPES.keys).to be_empty
  end
end
