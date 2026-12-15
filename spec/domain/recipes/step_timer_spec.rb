require "rails_helper"

RSpec.describe Recipes::StepTimer do
  describe ".minutes" do
    it "reads a duration written with a space, glued, or in full" do
      expect(described_class.minutes("Laisse mijoter 20 min.")).to eq(20)
      expect(described_class.minutes("Cuire 15min à feu doux")).to eq(15)
      expect(described_class.minutes("Repos : 45 minutes")).to eq(45)
    end

    it "keeps the first duration of a step" do
      expect(described_class.minutes("Dorer 5 min, puis couvrir 10 min")).to eq(5)
    end

    it "is nil without a duration, for a zero duration and for nothing" do
      expect(described_class.minutes("Mélanger les oeufs")).to be_nil
      expect(described_class.minutes("Servir à 0 min d'attente")).to be_nil
      expect(described_class.minutes(nil)).to be_nil
    end
  end
end
