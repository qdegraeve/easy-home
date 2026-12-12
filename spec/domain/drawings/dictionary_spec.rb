require "rails_helper"

RSpec.describe Drawings::Dictionary do
  it "finds the drawing of a word, whatever its accents and its case" do
    expect(described_class.find("Sortir les POUBELLES")).to eq(:bin)
    expect(described_class.find("Contrôle technique")).to eq(:wrench)
    expect(described_class.find("Préparer le dîner")).to eq(:pot)
  end

  it "does not take a word for another" do
    expect(described_class.find("Nourrir le chat")).to eq(:cat)
    expect(described_class.find("Faire les achats")).to eq(:cart)
    expect(described_class.find("Détailler le menu")).to be_nil
    expect(described_class.find("Trier les papiers")).to be_nil
  end

  it "knows nothing of the rest" do
    expect(described_class.find("Rendre la perceuse")).to be_nil
    expect(described_class.find("")).to be_nil
  end
end
