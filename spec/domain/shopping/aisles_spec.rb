require "rails_helper"

RSpec.describe Shopping::Aisles do
  it "proposes the aisles of a supermarket, then those of the household in alphabetical order" do
    order = described_class.for([ "Frais", nil, "Vrac", "Bricolage", "Vrac" ])

    expect(order.first(3)).to eq([ "Fruits et légumes", "Boulangerie", "Frais" ])
    expect(order.last(2)).to eq([ "Bricolage", "Vrac" ])
    expect(described_class.rank(nil, order)).to eq(order.size)
    expect(described_class.rank("Vrac", order)).to eq(order.size - 1)
  end
end
