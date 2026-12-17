require "rails_helper"

RSpec.describe DoneMenuComponent, type: :component do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-12-10 18:00")) { example.run } }

  def menu(days:, yesterday: true)
    described_class.new(id: "row_done_menu", what: "Tailler · Citronnier", days:, url: "/completion",
                        other_day_url: "/completion/new?from=sheet", params: { from: "sheet" }, yesterday:)
  end

  it "opens a menu: Fait hier posts yesterday, Un autre jour opens the dialog" do
    render_inline(menu(days: Date.new(2026, 12, 1)..Date.new(2026, 12, 10)))

    expect(page).to have_css("button[popovertarget='row_done_menu'][aria-label='Autres jours : Tailler · Citronnier']")
    popover = page.find("#row_done_menu[popover]", visible: :all)
    form = popover.find("form[action='/completion']", visible: :all)
    expect(form.all("input[type=hidden]", visible: :all).to_h { |input| [ input[:name], input.value ] })
      .to include("done_on" => "2026-12-09", "from" => "sheet")
    other_day = popover.find("a", visible: :all)
    expect([ other_day.text(:all).squish, other_day[:href], other_day["data-turbo-frame"] ])
      .to eq([ "Un autre jour…", "/completion/new?from=sheet", "modal" ])
  end

  it "has no Fait hier when yesterday is not possible, and no menu at all when only today is" do
    render_inline(menu(days: Date.new(2026, 12, 1)..Date.new(2026, 12, 10), yesterday: false))
    expect(page).to have_no_css("form", visible: :all)
    expect(page).to have_css("a", text: "Un autre jour…", visible: :all)

    render_inline(menu(days: Date.new(2026, 12, 10)..Date.new(2026, 12, 10)))
    expect(page).to have_no_css("button", visible: :all)
  end
end
