# The sections of the app, in the order of the phone wall and of the rail on a computer: adding one is a line here and
# in LARGE_ORDER, its name (sections.* in the locales), its address (SectionsHelper) and its poster (app/views/wall).
# Réglages stays last.
#
# ink: its color (Ui::Inks). drawing: its drawing. size: the place of its poster on the wall, in cells (Wall::Layout).
# across_households: a section of research (recipes, addresses) shows the whole community of the account, not only the
# active household, so it has no "change household" line (ADR 0033).
Section = Data.define(:key, :ink, :drawing, :size, :across_households) do
  def initialize(key:, ink:, drawing:, size:, across_households: false)
    super
  end

  def self.all
    self::ALL
  end

  # The sizes in the order of the 8-column wall (LARGE_ORDER), for the sections given (those visible).
  def self.large_wall_sizes(sizes)
    self::LARGE_ORDER.filter_map { |key| [ key, sizes.fetch(key) ] if sizes.key?(key) }.to_h
  end

  def self.find(key)
    all.find { |section| section.key == key }
  end
end

Section::ALL = [
  Section.new(key: :today, ink: :yellow, drawing: :sun, size: [ 4, 2 ]),
  Section.new(key: :agenda, ink: :blue, drawing: :calendar, size: [ 2, 2 ]),
  Section.new(key: :plants, ink: :green, drawing: :monstera, size: [ 2, 1 ]),
  Section.new(key: :house, ink: :lilac, drawing: :house, size: [ 2, 1 ]),
  Section.new(key: :kitchen, ink: :coral, drawing: :pot, size: [ 2, 1 ], across_households: true),
  Section.new(key: :equipment, ink: :sky, drawing: :wrench, size: [ 2, 1 ]),
  Section.new(key: :infos, ink: :cream, drawing: :note, size: [ 2, 1 ]),
  Section.new(key: :shopping, ink: :pink, drawing: :cart, size: [ 2, 2 ]),
  Section.new(key: :addresses, ink: :orange, drawing: :book, size: [ 2, 1 ], across_households: true),
  Section.new(key: :settings, ink: :navy, drawing: :sliders, size: [ 4, 1 ])
].freeze

# The order of the posters on the 8-column wall (a computer): first-fit cannot give the layout of the phone and that of
# the computer from one order. Shopping and Equipment under Aujourd'hui, Cuisine above Réglages, away from Adresses
# (docs/conception/cuisine.md).
Section::LARGE_ORDER = [
  :today, :agenda, :plants, :house, :shopping, :equipment, :kitchen, :infos, :addresses, :settings
].freeze
