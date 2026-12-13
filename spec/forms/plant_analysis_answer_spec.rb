require "rails_helper"

RSpec.describe PlantAnalysisAnswer do
  let(:raw) { FakePlantAnalyzer::ANSWER.deep_dup }

  it "accepts an answer that fits the schema and maps it to analysis attributes" do
    answer = described_class.new(raw)

    expect(answer).to be_valid
    expect(answer.attributes).to include(
      health: "watch", species_name: "Citrus limon", species_common_name: "Citronnier",
      species_confidence: "high", watering_interval_days: 4
    )
    expect(answer.attributes[:actions]).to eq([ raw["actions"].first ])
  end

  it "accepts an answer at the upper bounds: 600 characters of observations, 3 actions of 700 characters" do
    raw["observations"] = "a" * 600
    raw["actions"] = Array.new(3) { raw["actions"].first.merge("details" => "a" * 700) }

    expect(described_class.new(raw)).to be_valid
  end

  {
    "an unknown health" => ->(raw) { raw["health"] = "dying" },
    "a missing species" => ->(raw) { raw.delete("species") },
    "an unknown confidence" => ->(raw) { raw["species"]["confidence"] = "sure" },
    "an interval of 0 days" => ->(raw) { raw["watering_interval_days"] = 0 },
    "an interval as text" => ->(raw) { raw["watering_interval_days"] = "4" },
    "observations over 600 characters" => ->(raw) { raw["observations"] = "a" * 601 },
    "more than 3 actions" => ->(raw) { raw["actions"] = Array.new(4) { raw["actions"].first } },
    "action details over 700 characters" => ->(raw) { raw["actions"].first["details"] = "a" * 701 },
    "an action without title" => ->(raw) { raw["actions"].first["title"] = " " },
    "an action due in 61 days" => ->(raw) { raw["actions"].first["due_in_days"] = 61 },
    "something that is not an object" => ->(raw) { raw.clear }
  }.each do |label, change|
    it "rejects #{label}" do
      change.call(raw)

      expect(described_class.new(raw)).not_to be_valid
    end
  end

  it "rejects an answer that is not a hash" do
    expect(described_class.new("free text")).not_to be_valid
  end
end
