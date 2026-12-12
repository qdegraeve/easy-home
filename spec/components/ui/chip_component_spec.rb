require "rails_helper"

RSpec.describe Ui::ChipComponent, type: :component do
  it "says which one is chosen, as a link or as a button" do
    render_inline(described_class.new(href: "/shopping", selected: true)) { "Tout" }
    expect(page).to have_css("a[aria-current=page]", text: "Tout")

    render_inline(described_class.new(selected: true)) { "Tout" }
    expect(page).to have_css("button[aria-pressed=true]", text: "Tout")
  end

  it "says which ones are not" do
    render_inline(described_class.new) { "Jardinerie" }
    expect(page).to have_css("button[aria-pressed=false]")

    render_inline(described_class.new(href: "/shopping")) { "Jardinerie" }
    expect(page).to have_no_css("a[aria-current]")
  end
end
