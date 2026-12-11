require "rails_helper"

RSpec.describe Ui::SegmentsComponent, type: :component do
  it "links to each view, the one shown marked as such" do
    render_inline(described_class.new(label: "Vues")) do |segments|
      segments.with_segment(text: "Jour", href: "/day", current: true)
      segments.with_segment(text: "Mois", href: "/month", data: { turbo_action: "replace" })
    end

    links = page.find("nav[aria-label=Vues]").all("a")
    expect(links.map { |link| [ link.text, link["href"], link["aria-current"], link["data-turbo-action"] ] })
      .to eq([ [ "Jour", "/day", "page", nil ], [ "Mois", "/month", nil, "replace" ] ])
  end
end
