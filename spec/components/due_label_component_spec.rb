require "rails_helper"

RSpec.describe DueLabelComponent, type: :component do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 23:30")) { example.run } }

  {
    "2026-11-14" => "prévu il y a 2 j",
    "2026-11-15" => "prévu hier",
    "2026-11-16" => "aujourd'hui",
    "2026-11-17" => "demain",
    "2026-11-20" => "dans 4 j"
  }.each do |due_on, label|
    it "shows \"#{label}\" for an occurrence due on #{due_on}" do
      render_inline(described_class.new(due_on: Date.parse(due_on)))

      expect(page).to have_text(label)
    end
  end

  it "stays calm for a late occurrence and stresses today" do
    render_inline(described_class.new(due_on: Date.parse("2026-11-15")))
    expect(page).to have_no_css("span.text-alert")

    render_inline(described_class.new(due_on: Date.parse("2026-11-16")))
    expect(page).to have_css("span.font-extrabold", text: "aujourd'hui")
  end

  it "shows in red, on its day and once late, a task that must not be missed" do
    render_inline(described_class.new(due_on: Date.parse("2026-11-15"), critical: true))
    expect(page).to have_css("span.text-alert", text: "prévu hier")

    render_inline(described_class.new(due_on: Date.parse("2026-11-16"), critical: true))
    expect(page).to have_css("span.text-alert", text: "aujourd'hui")

    render_inline(described_class.new(due_on: Date.parse("2026-11-17"), critical: true))
    expect(page).to have_no_css("span.text-alert")
  end

  it "counts in months from two months on, then in years" do
    { "2027-01-14" => "dans 59 j", "2027-01-15" => "dans 2 mois", "2027-02-16" => "dans 3 mois",
      "2027-11-10" => "dans 12 mois", "2027-11-16" => "dans 1 an", "2028-11-16" => "dans 2 ans" }.each do |on, label|
      render_inline(described_class.new(due_on: Date.parse(on)))
      expect(page).to have_text(label), on
    end
  end
end
