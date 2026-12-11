require "rails_helper"

RSpec.describe Wall::Layout do
  let(:sizes) { Section.all.to_h { |section| [ section.key, section.size ] } }

  def cells(layout)
    layout.places.values.flat_map(&:cells)
  end

  it "fills the wall without a hole nor an overlap, on a phone and on a computer, whatever the sections" do
    optional = sizes.keys - [ :today, :settings ]
    (0..optional.size).flat_map { |count| optional.combination(count).to_a }.each do |hidden|
      [ 4, 8 ].each do |columns|
        layout = described_class.new(sizes: sizes.except(*hidden), columns:)
        all = (0...layout.rows).to_a.product((0...columns).to_a)

        expect(cells(layout).tally.values.uniq).to eq([ 1 ]), "overlap without #{hidden} on #{columns}"
        expect(cells(layout)).to match_array(all), "hole without #{hidden} on #{columns}"
      end
    end
  end

  it "keeps the first poster at the top left, at least as large as asked" do
    place = described_class.new(sizes:, columns: 8).places.fetch(:today)

    expect(place).to have_attributes(x: 0, y: 0, width: be >= 4, height: be >= 3)
  end

  it "is empty without a poster" do
    expect(described_class.new(sizes: {}, columns: 4)).to have_attributes(places: {}, rows: 0)
  end
end
