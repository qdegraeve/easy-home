require "rails_helper"

RSpec.describe Ui::SheetHeadComponent, type: :component do
  it "shows the title, the way back, the bar and the tabs, the one opened marked" do
    render_inline(described_class.new(title: "Monstera", ink: :green, back_url: "/plants", back_label: "← Plantes",
                                      tabs_label: "Parties de la fiche")) do |head|
      head.with_bar { "Prochain arrosage : demain" }
      head.with_tab(label: "Soins", href: "/plants/1", ink: :yellow, current: true)
      head.with_tab(label: "Photos", href: "/plants/1?tab=photos", ink: :pink, count: 3)
    end

    expect(page).to have_css("h1", text: "Monstera", count: 1)
    expect(page).to have_link("← Plantes", href: "/plants")
    expect(page).to have_content("Prochain arrosage : demain")
    expect(page).to have_css("nav[aria-label='Parties de la fiche'] a[aria-current=page]", text: "Soins")
    expect(page).to have_css("nav a[data-turbo-action=replace]", text: "Photos 3")
  end

  it "shows the photo in place of the drawing, and neither bar nor tabs without any" do
    render_inline(described_class.new(title: "Monstera", ink: :green, drawing: :monstera)) do |head|
      head.with_photo { "La photo" }
    end

    expect(page).to have_content("La photo")
    expect(page).to have_no_css("svg")
    expect(page).to have_no_css("nav")
    expect(page).to have_no_css("[data-ink=navy]")
  end
end
