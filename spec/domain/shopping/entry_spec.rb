require "rails_helper"

RSpec.describe Shopping::Entry do
  def parse(text)
    entry = described_class.parse(text)
    [ entry.name, entry.quantity ]
  end

  it "reads a count in front or after an x as the quantity" do
    expect(parse("3 avocats")).to eq([ "Avocats", "3" ])
    expect(parse("3 lardons")).to eq([ "Lardons", "3" ])
    expect(parse("lait x2")).to eq([ "Lait", "2" ])
    expect(parse("lait ×2")).to eq([ "Lait", "2" ])
    expect(parse("Lait X 12")).to eq([ "Lait", "12" ])
  end

  it "reads an amount with its unit, attached or not, with or without de, in front or at the end" do
    expect(parse("500g de riz")).to eq([ "Riz", "500 g" ])
    expect(parse("500 g de riz")).to eq([ "Riz", "500 g" ])
    expect(parse("500 g farine")).to eq([ "Farine", "500 g" ])
    expect(parse("1 l d'eau")).to eq([ "Eau", "1 l" ])
    expect(parse("1 l d’eau")).to eq([ "Eau", "1 l" ])
    expect(parse("1,5 L de lait")).to eq([ "Lait", "1,5 L" ])
    expect(parse("2 paquets de pâtes")).to eq([ "Pâtes", "2 paquets" ])
    expect(parse("riz 500g")).to eq([ "Riz", "500 g" ])
  end

  it "keeps the text as the name otherwise, with a capital letter and single spaces" do
    expect(parse("  piles   AA ")).to eq([ "Piles AA", nil ])
    expect(parse("7up")).to eq([ "7up", nil ])
    expect(parse("Box")).to eq([ "Box", nil ])
    expect(parse("Duplex2")).to eq([ "Duplex2", nil ])
    expect(parse("1000 bornes")).to eq([ "1000 bornes", nil ])
    expect(parse("500 g")).to eq([ "500 g", nil ])
    expect(parse("2 pots")).to eq([ "2 pots", nil ])
    expect(parse("3 l'oignon")).to eq([ "L'oignon", "3" ])
    expect(parse("")).to eq([ "", nil ])
  end

  it "gives the key of the name, without the quantity" do
    expect(described_class.parse("2 Œufs").key).to eq("oeuf")
  end
end
