require "rails_helper"

RSpec.describe Shopping::Entry do
  def parse(text)
    entry = described_class.parse(text)
    [ entry.name, entry.quantity ]
  end

  it "reads a count in front or after an x as the quantity" do
    expect(parse("3 avocats")).to eq([ "Avocats", "3" ])
    expect(parse("lait x2")).to eq([ "Lait", "2" ])
    expect(parse("lait ×2")).to eq([ "Lait", "2" ])
    expect(parse("Lait X 12")).to eq([ "Lait", "12" ])
  end

  it "keeps the text as the name otherwise, with a capital letter and single spaces" do
    expect(parse("  piles   AA ")).to eq([ "Piles AA", nil ])
    expect(parse("7up")).to eq([ "7up", nil ])
    expect(parse("Box")).to eq([ "Box", nil ])
    expect(parse("Duplex2")).to eq([ "Duplex2", nil ])
    expect(parse("1000 bornes")).to eq([ "1000 bornes", nil ])
    expect(parse("500 g farine")).to eq([ "500 g farine", nil ])
    expect(parse("2 L lait")).to eq([ "2 L lait", nil ])
    expect(parse("3 lardons")).to eq([ "Lardons", "3" ])
    expect(parse("")).to eq([ "", nil ])
  end

  it "gives the key of the name, without the quantity" do
    expect(described_class.parse("2 Œufs").key).to eq("oeufs")
  end
end
