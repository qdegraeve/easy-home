require "rails_helper"

RSpec.describe Drawings::Pattern do
  let(:texts) { (1..60).map { |number| "Tâche #{number}" } }

  it "is always the same for the same text, spaces and case aside" do
    expect(described_class.new(" Rendre la perceuse").paths).to eq(described_class.new("rendre la perceuse").paths)
  end

  it "stays the same from a day and a device to another" do
    expect(described_class.new("Rendre la perceuse").paths.first)
      .to eq([ "ink-a", "M12 100a88 88 0 1 0 176 0a88 88 0 1 0-176 0z" ])
  end

  it "varies from a text to another" do
    expect(texts.map { |text| described_class.new(text).paths }.uniq.size).to be > 10
    expect(texts.map { |text| described_class.new(text).paths.size }.uniq).to contain_exactly(4, 5, 9)
  end

  it "only draws in the inks, whatever the text" do
    paths = [ *texts, "" ].flat_map { |text| described_class.new(text).paths }

    expect(paths.map(&:first).uniq).to contain_exactly("ink-a", "ink-b", "ink-line")
    expect(paths.map(&:last)).to all(match(/\AM[\d .\-a-z]+\z/i))
  end
end
