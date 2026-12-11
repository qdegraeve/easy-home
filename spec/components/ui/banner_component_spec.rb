require "rails_helper"

RSpec.describe Ui::BannerComponent, type: :component do
  it "names the page on the ink of its section, and leads to the wall" do
    render_inline(described_class.new(title: "Agenda", ink: :blue, home_url: "/", home_label: "Le mur")) do |banner|
      banner.with_action { "Ajouter" }
    end

    expect(page).to have_css("header[data-ink=blue] h1", text: "Agenda")
    expect(page).to have_css("a[href='/'][aria-label='Le mur']")
    expect(page).to have_text("Ajouter")
  end

  it "leads to the page above rather than to the wall, when there is one" do
    render_inline(described_class.new(title: "Ficus", ink: :green, home_url: "/", home_label: "Le mur",
                                      back_url: "/plants", back_label: "Plantes"))

    expect(page).to have_css("a[href='/plants'][aria-label=Plantes]")
    expect(page).to have_no_css("a[href='/']")
  end
end
