require "rails_helper"

RSpec.describe Shopping::Groups do
  # Plain values: the layout needs nothing more from articles and stores.
  let(:leclerc) { Data.define(:id, :name).new(1, "Leclerc") }
  let(:pharmacy) { leclerc.with(id: 2, name: "Pharmacie") }
  let(:aisles) { Shopping::Aisles.for([ "Piles" ]) }
  let(:items) do
    item = Data.define(:name, :store_id, :aisle)
    [
      item.new("Piles", nil, nil), item.new("Beurre", 1, "Frais"), item.new("Pain", 1, "Boulangerie"),
      item.new("Dentifrice", 2, "Hygiène"), item.new("Sel", 1, nil), item.new("Lait", 1, "Frais")
    ]
  end

  def layout(selected = nil)
    described_class.new(items:, stores: [ leclerc, pharmacy ], aisles:, selected:).to_a.map do |group|
      [ group.store&.name, group.aisles.map { |aisle, rows| [ aisle, rows.map(&:name) ] } ]
    end
  end

  it "groups by store, N'importe où last, then by aisle in the order of a supermarket, without aisle last" do
    expect(layout).to eq([
      [ "Leclerc", [ [ "Boulangerie", [ "Pain" ] ], [ "Frais", [ "Beurre", "Lait" ] ], [ nil, [ "Sel" ] ] ] ],
      [ "Pharmacie", [ [ "Hygiène", [ "Dentifrice" ] ] ] ],
      [ nil, [ [ nil, [ "Piles" ] ] ] ]
    ])
  end

  it "shows a store chosen with what is found anywhere" do
    expect(layout(pharmacy)).to eq([
      [ "Pharmacie", [ [ "Hygiène", [ "Dentifrice" ] ] ] ],
      [ nil, [ [ nil, [ "Piles" ] ] ] ]
    ])
  end

  it "keeps the stores without articles for the columns, in their place, and N'importe où only with articles" do
    garden = leclerc.with(id: 3, name: "Jardinerie")
    stores = [ garden, leclerc, pharmacy ]
    some = items.reject { |item| item.store_id.nil? }

    columns = described_class.new(items: some, stores:, aisles:).columns
    expect(columns.map { |group| [ group.store&.name, group.aisles.size ] })
      .to eq([ [ "Jardinerie", 0 ], [ "Leclerc", 3 ], [ "Pharmacie", 1 ] ])
    expect(described_class.new(items: some, stores:, aisles:, selected: garden).columns.map(&:store)).to eq([ garden ])
  end
end
