require "rails_helper"

RSpec.describe Recipes::StepTimer do
  describe ".minutes" do
    it "reads minutes written with a space, glued, in full or as a single one" do
      expect(described_class.minutes("Laisse mijoter 20 min.")).to eq(20)
      expect(described_class.minutes("Cuire 15min à feu doux")).to eq(15)
      expect(described_class.minutes("Repos : 45 minutes")).to eq(45)
      expect(described_class.minutes("Attendre 1 minute")).to eq(1)
    end

    it "reads hours, alone or with minutes" do
      expect(described_class.minutes("Cuire 1 h 30")).to eq(90)
      expect(described_class.minutes("Cuire 1 h 30 min")).to eq(90)
      expect(described_class.minutes("Cuire 1h30")).to eq(90)
      expect(described_class.minutes("Cuire 1 heure")).to eq(60)
      expect(described_class.minutes("Cuire 2 heures")).to eq(120)
      expect(described_class.minutes("Cuire 1 h")).to eq(60)
    end

    it "does not take a word that starts like a unit for a duration" do
      expect(described_class.minutes("Ajouter 2 mini-poivrons")).to be_nil
      expect(described_class.minutes("Ajouter 12 mini poivrons")).to be_nil
      expect(described_class.minutes("Couper 4 minces tranches")).to be_nil
      expect(described_class.minutes("Compter 10 minimum")).to be_nil
      expect(described_class.minutes("Ajouter 3 haricots")).to be_nil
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
