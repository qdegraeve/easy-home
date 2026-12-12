require "rails_helper"

RSpec.describe Ui::BlockComponent, type: :component do
  it "names the block by its title, in its ink, with its action at the foot" do
    render_inline(described_class.new(title: "Analyse", id: "analysis", ink: :yellow)) do |block|
      block.with_foot { "Nouvelle analyse" }
      "En forme"
    end

    expect(page).to have_css("section[aria-labelledby=analysis] h3#analysis[data-ink=yellow]", text: "Analyse")
    expect(page).to have_content("En forme")
    expect(page).to have_content("Nouvelle analyse")
  end

  it "takes a lighter shade of its ink, as the tab of a sheet that holds it" do
    render_inline(described_class.new(title: "Journal", id: "journal", ink: :green, shade: 2)) { "Arrosé" }

    expect(page).to have_css("h3#journal[data-ink=green][data-shade='2']")
    expect { described_class.new(ink: :green, shade: 4) }.to raise_error(ArgumentError, /Unknown shade 4/)
    expect { described_class.new(ink: :navy, shade: 1) }.to raise_error(ArgumentError, /whose text is light/)
  end

  it "is a frame alone without a title" do
    render_inline(described_class.new(ink: :pink)) { "Un fil" }

    expect(page).to have_css("section:not([aria-labelledby])", text: "Un fil")
    expect(page).to have_no_css("h3")
  end
end
