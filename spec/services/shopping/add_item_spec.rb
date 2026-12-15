require "rails_helper"

RSpec.describe Shopping::AddItem do
  let(:household) { create(:household) }
  let(:user) { create(:user) }
  let(:other) { create(:user) }

  def add(text, by: user)
    described_class.new.call(household:, user: by, text:)
  end

  it "adds the article typed, its count as the quantity, by its author, and refreshes the list" do
    item = nil
    expect { item = add("3 avocats").value! }.to refresh_the_list_of(household)

    expect(item).to have_attributes(name: "Avocats", quantity: "3", added_by: user, checked_at: nil)
  end

  it "never adds an article twice: the line already there takes the quantity typed, or keeps its own" do
    first = add("lait x2", by: other).value!

    expect(add("Lait").value!).to eq(first)
    expect(first.reload).to have_attributes(quantity: "2", added_by: other)
    expect(add("LAIT x6").value!.reload).to have_attributes(name: "LAIT", quantity: "6")
    expect(household.shopping_items.count).to eq(1)
  end

  it "unchecks an article in the basket" do
    item = create(:shopping_item, :checked, household:, name: "Pain", checked_by: other)

    add("pain")

    expect(item.reload).to have_attributes(checked_at: nil, checked_by: nil)
  end

  it "brings a cleared article back as new, at the end of the list, without its old quantity" do
    item = create(:shopping_item, :cleared, household:, name: "Café", quantity: "3", added_by: other)
    milk = create(:shopping_item, household:, name: "Lait")

    expect(add("café").value!).to eq(item)
    expect(item.reload).to have_attributes(cleared_at: nil, checked_at: nil, quantity: nil, added_by: user)
    expect(household.shopping_items.listed.order(:created_at)).to eq([ milk, item ])
  end

  it "finds the line another member has just added, instead of refusing the article" do
    theirs = create(:shopping_item, household:, name: "Lait", added_by: other)
    # The first look happens before the other member's line is saved.
    looks = 0
    allow(ShoppingItem).to receive(:find_or_initialize_by).and_wrap_original do |original, **attributes|
      (looks += 1) == 1 ? ShoppingItem.new(household:, name: "Lait") : original.call(**attributes)
    end

    expect(add("lait x2").value!).to eq(theirs)
    expect(theirs.reload.quantity).to eq("2")
  end

  it "refuses an empty name" do
    result = nil
    expect { result = add("   ") }.not_to refresh_the_list_of(household)

    expect(result.failure).to match([ :invalid, an_instance_of(ShoppingItem) ])
    expect(household.shopping_items).to be_empty
  end
  it "puts the article in the store chosen, even one already in the list elsewhere, and keeps its own otherwise" do
    leclerc, pharmacy = create(:store, household:, name: "Leclerc"), create(:store, household:, name: "Pharmacie")
    toothpaste = create(:shopping_item, household:, name: "Dentifrice", store: pharmacy)

    expect(described_class.new.call(household:, user:, text: "Lait", store: leclerc).value!.store).to eq(leclerc)
    expect(described_class.new.call(household:, user:, text: "dentifrice", store: leclerc).value!).to eq(toothpaste)
    expect(toothpaste.reload.store).to eq(leclerc)
    expect(add("dentifrice").value!.reload.store).to eq(leclerc)
    expect(add("Piles").value!.store).to be_nil
  end

  describe "with an entry built by the caller" do
    def add_entry(name, quantity, **options)
      described_class.new.call(household:, user:, entry: Shopping::Entry.new(name, quantity), **options)
    end

    it "takes the name and the quantity as they are, without reading them as a typed text" do
      item = add_entry("7up", "2 l").value!
      other_item = add_entry("3 avocats", nil).value!

      expect(item).to have_attributes(name: "7up", quantity: "2 l", added_by: user)
      expect(other_item).to have_attributes(name: "3 avocats", quantity: nil)
    end

    it "brings a cleared article back as new, with the quantity given" do
      item = create(:shopping_item, :cleared, household:, name: "Riz", quantity: "1 kg")

      expect(add_entry("Riz", "400 g").value!).to eq(item)
      expect(item.reload).to have_attributes(cleared_at: nil, quantity: "400 g")
    end

    it "refuses a name that is too long" do
      result = add_entry("a" * 101, nil)

      expect(result.failure).to match([ :invalid, an_instance_of(ShoppingItem) ])
    end
  end

  describe "overwrite: false" do
    def add_without_overwriting(name, quantity, **options)
      described_class.new.call(
        household:, user:, entry: Shopping::Entry.new(name, quantity), overwrite: false, **options
      )
    end

    it "fails on an article to buy or in the basket and leaves it exactly as it is" do
      to_buy = create(:shopping_item, household:, name: "Riz", quantity: "1 kg", added_by: other)
      basket = create(:shopping_item, :checked, household:, name: "Lait", quantity: "2", checked_by: other)
      before = [ to_buy, basket ].map { |item| item.reload.attributes }

      results = [ add_without_overwriting("riz", "400 g"), add_without_overwriting("LAIT", nil) ]

      expect(results.map { |result| result.failure.first }).to eq([ :exists, :exists ])
      expect([ to_buy, basket ].map { |item| item.reload.attributes }).to eq(before)
    end

    it "adds a new article and brings a cleared one back" do
      cleared = create(:shopping_item, :cleared, household:, name: "Café", quantity: "3")

      expect(add_without_overwriting("Pain", "1").value!).to have_attributes(name: "Pain", quantity: "1")
      expect(add_without_overwriting("café", "2").value!).to eq(cleared)
      expect(cleared.reload).to have_attributes(cleared_at: nil, quantity: "2", added_by: user)
    end
  end

  describe "refresh: false" do
    it "saves the article without refreshing the list, for a caller that refreshes once at the end" do
      item = nil
      expect { item = described_class.new.call(household:, user:, text: "Lait", refresh: false).value! }
        .not_to refresh_the_list_of(household)

      expect(item).to be_persisted
    end
  end
end
