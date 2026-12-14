require "rails_helper"

RSpec.describe ContactGroupsQuery do
  let(:household) { create(:household) }

  def contact(name, category = "other", **attributes)
    create(:contact, household:, name:, category:, **attributes)
  end

  def names(groups)
    groups.map { |key, contacts| [ key, contacts.map(&:name) ] }
  end

  it "puts the favorites first, then the categories in the order of the catalogue, without the empty ones" do
    contact("Zoé Plombier", "repairs")
    contact("Dr Payet", "health", favorite: true)
    contact("Snack Lulu", "restaurants")
    contact("Pharmacie", "health")

    groups = described_class.new(household.contacts).call

    expect(names(groups)).to eq(
      [
        [ :favorites, [ "Dr Payet" ] ],
        [ "health", [ "Pharmacie" ] ],
        [ "repairs", [ "Zoé Plombier" ] ],
        [ "restaurants", [ "Snack Lulu" ] ]
      ]
    )
  end

  it "sorts a group alphabetically, whatever the accents and the case" do
    contact("zèbre")
    contact("Éric")
    contact("Alain")
    contact("eve")

    expect(names(described_class.new(household.contacts).call)).to eq(
      [ [ "other", [ "Alain", "Éric", "eve", "zèbre" ] ] ]
    )
  end

  it "groups a category gone from the catalogue with Autre" do
    contact("Ancien").update_columns(category: "gone") # a key removed from the catalogue since

    expect(names(described_class.new(household.contacts).call)).to eq([ [ "other", [ "Ancien" ] ] ])
  end

  it "is empty without an address" do
    expect(described_class.new(household.contacts).call).to eq([])
  end
end
