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

  it "is a frame alone without a title" do
    render_inline(described_class.new(ink: :pink)) { "Un fil" }

    expect(page).to have_css("section:not([aria-labelledby])", text: "Un fil")
    expect(page).to have_no_css("h3")
  end
end
