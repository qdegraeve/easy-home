require "rails_helper"

RSpec.describe Shopping::Groups do
  # Plain values: the layout needs nothing more from articles and stores.
  let(:supermarket) { Data.define(:id, :name).new(1, "Supermarché") }
  let(:pharmacy) { supermarket.with(id: 2, name: "Pharmacie") }
  let(:aisles) { Shopping::Aisles.for([ "Piles" ]) }
  let(:items) do
    item = Data.define(:name, :store_id, :aisle)
    [
      item.new("Piles", nil, nil), item.new("Beurre", 1, "Frais"), item.new("Pain", 1, "Boulangerie"),
      item.new("Dentifrice", 2, "Hygiène"), item.new("Sel", 1, nil), item.new("Lait", 1, "Frais")
    ]
  end

  it "groups by store, N'importe où last, then by aisle in the order of a supermarket, without aisle last" do
    columns = described_class.new(items:, stores: [ supermarket, pharmacy ], aisles:).columns
    expect(columns.map { |group| [ group.store&.name, group.aisles.map { |aisle, rows| [ aisle, rows.map(&:name) ] } ] })
      .to eq([
        [ "Supermarché", [ [ "Boulangerie", [ "Pain" ] ], [ "Frais", [ "Beurre", "Lait" ] ], [ nil, [ "Sel" ] ] ] ],
        [ "Pharmacie", [ [ "Hygiène", [ "Dentifrice" ] ] ] ],
        [ nil, [ [ nil, [ "Piles" ] ] ] ]
      ])
  end

  it "keeps the stores without articles, in their place, and N'importe où only with articles" do
    garden = supermarket.with(id: 3, name: "Jardinerie")
    some = items.reject { |item| item.store_id.nil? }

    columns = described_class.new(items: some, stores: [ garden, supermarket, pharmacy ], aisles:).columns
    expect(columns.map { |group| [ group.store&.name, group.aisles.size ] })
      .to eq([ [ "Jardinerie", 0 ], [ "Supermarché", 3 ], [ "Pharmacie", 1 ] ])
  end
end
