require "rails_helper"

RSpec.describe Wall::Layout do
  let(:sizes) { Section.all.to_h { |section| [ section.key, section.size ] } }
  let(:large_sizes) { Section.large_wall_sizes(sizes) }

  def cells(layout)
    layout.places.values.flat_map(&:cells)
  end

  it "fills the wall without a hole nor an overlap, on a phone and on a computer, whatever the sections" do
    optional = sizes.keys - [ :today, :settings ]
    (0..optional.size).flat_map { |count| optional.combination(count).to_a }.each do |hidden|
      [ 4, 8 ].each do |columns|
        shown = sizes.except(*hidden)
        layout = described_class.new(sizes: columns == 8 ? Section.large_wall_sizes(shown) : shown, columns:)
        all = (0...layout.rows).to_a.product((0...columns).to_a)

        expect(cells(layout).tally.values.uniq).to eq([ 1 ]), "overlap without #{hidden} on #{columns}"
        expect(cells(layout)).to match_array(all), "hole without #{hidden} on #{columns}"
      end
    end
  end

  it "keeps the first poster at the top left, at least as large as asked" do
    place = described_class.new(sizes: large_sizes, columns: 8).places.fetch(:today)

    expect(place).to have_attributes(x: 0, y: 0, width: be >= 4, height: be >= 2)
  end

  def places_of(layout)
    layout.places.transform_values { |place| [ place.x, place.y, place.width, place.height ] }
  end

  it "lays the wall out as designed on a phone, Adresses above Réglages" do
    expect(places_of(described_class.new(sizes:, columns: 4))).to eq(
      today: [ 0, 0, 4, 2 ],
      agenda: [ 0, 2, 2, 2 ],
      plants: [ 2, 2, 2, 1 ],
      house: [ 2, 3, 2, 1 ],
      kitchen: [ 0, 4, 2, 1 ],
      equipment: [ 2, 4, 2, 1 ],
      infos: [ 0, 5, 2, 1 ],
      shopping: [ 2, 5, 2, 2 ],
      addresses: [ 0, 6, 2, 1 ],
      settings: [ 0, 7, 4, 1 ]
    )
  end

  it "lays the wall out as designed on a computer, without a hole" do
    layout = described_class.new(sizes: large_sizes, columns: 8)

    expect(places_of(layout)).to eq(
      today: [ 0, 0, 4, 2 ],
      agenda: [ 4, 0, 2, 2 ],
      plants: [ 6, 0, 2, 1 ],
      house: [ 6, 1, 2, 1 ],
      shopping: [ 0, 2, 2, 2 ],
      kitchen: [ 2, 2, 2, 1 ],
      equipment: [ 4, 2, 2, 1 ],
      infos: [ 6, 2, 2, 1 ],
      addresses: [ 2, 3, 2, 1 ],
      settings: [ 4, 3, 4, 1 ]
    )
    expect(cells(layout)).to match_array((0...layout.rows).to_a.product((0...8).to_a))
  end

  it "puts the last poster on a row of its own where it would close a hole off" do
    visible_sizes = sizes.except(:shopping)
    layout = described_class.new(sizes: Section.large_wall_sizes(visible_sizes), columns: 8)

    expect(layout.places.fetch(:settings)).to have_attributes(x: 0, width: 8, y: layout.rows - 1)
  end

  it "fills the wall of a guest, who sees neither the infos, the addresses nor the recipes" do
    guest_sizes = sizes.except(:infos, :addresses, :kitchen)

    [ 4, 8 ].each do |columns|
      layout = described_class.new(
        sizes: columns == 8 ? Section.large_wall_sizes(guest_sizes) : guest_sizes,
        columns:
      )

      expect(cells(layout)).to match_array((0...layout.rows).to_a.product((0...columns).to_a))
    end
  end

  it "is empty without a poster" do
    expect(described_class.new(sizes: {}, columns: 4)).to have_attributes(places: {}, rows: 0)
  end
end
