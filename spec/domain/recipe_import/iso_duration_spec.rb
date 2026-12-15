require "rails_helper"

RSpec.describe RecipeImport::IsoDuration do
  it "reads hours, minutes and seconds in minutes" do
    expect(described_class.minutes("PT45M")).to eq(45)
    expect(described_class.minutes("PT1H")).to eq(60)
    expect(described_class.minutes("PT1H30M")).to eq(90)
    expect(described_class.minutes("PT90M")).to eq(90)
    expect(described_class.minutes("PT2H5M")).to eq(125)
    expect(described_class.minutes("PT0M")).to eq(0)
  end

  it "reads days and weeks, with or without a time" do
    expect(described_class.minutes("P1D")).to eq(1_440)
    expect(described_class.minutes("P0DT45M")).to eq(45)
    expect(described_class.minutes("P1DT2H")).to eq(1_560)
    expect(described_class.minutes("P1W")).to eq(10_080)
  end

  it "rounds seconds and fractions to the nearest minute" do
    expect(described_class.minutes("PT30S")).to eq(1)
    expect(described_class.minutes("PT29S")).to eq(0)
    expect(described_class.minutes("PT1M31S")).to eq(2)
    expect(described_class.minutes("PT1.5H")).to eq(90)
    expect(described_class.minutes("PT0,5H")).to eq(30)
  end

  it "ignores the case and the spaces around" do
    expect(described_class.minutes(" pt20m ")).to eq(20)
  end

  it "does not read what has no fixed length or is not a duration" do
    [ "P1Y", "P2M", "P1Y2M3DT4H", "P", "PT", "P1DT", "45", "45 min", "1h30", "PT-5M", "PTM", "PT1H1H", "", nil, 45, [] ]
      .each { |value| expect(described_class.minutes(value)).to be_nil, value.inspect }
  end

  it "does not mix up the months of the date part with the minutes of the time part" do
    expect(described_class.minutes("P1M")).to be_nil
    expect(described_class.minutes("PT1M")).to eq(1)
  end
end
