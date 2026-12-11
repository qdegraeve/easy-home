require "rails_helper"

RSpec.describe Ui::RowComponent, type: :component do
  it "makes its text one link, with its actions apart from it" do
    render_inline(described_class.new(title: "Arroser", detail: "Ficus", href: "/plants/1")) do |row|
      row.with_tile { "Dessin" }
      row.with_below { "Reporter" }
      row.with_action { "Fait" }
      row.with_action { "Modifier" }
    end

    expect(page.find("a[href='/plants/1']").text.squish).to eq("Arroser Ficus")
    expect(page.text.squish).to eq("Dessin Arroser Ficus Reporter FaitModifier")
  end

  it "leads nowhere without an address" do
    render_inline(described_class.new(title: "Arroser"))

    expect(page).to have_text("Arroser")
    expect(page).to have_no_css("a")
  end
end
