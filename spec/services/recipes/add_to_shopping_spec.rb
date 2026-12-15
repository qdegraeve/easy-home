require "rails_helper"

RSpec.describe Recipes::AddToShopping do
  let(:household) { create(:household) }
  let(:user) { create(:user) }
  let(:other) { create(:user) }
  let(:recipe) do
    create(
      :recipe,
      household:,
      servings: 4,
      ingredients: "400 g de riz\n2 tomates\nsel, poivre\n1/2 citron"
    )
  end

  def add(indexes, servings: 4, for_recipe: recipe)
    described_class.new.call(household:, user:, recipe: for_recipe, servings:, ingredient_indexes: indexes)
  end

  it "adds the ingredients chosen with their name and their quantity for the people wanted, by the user" do
    outcome = nil
    expect { outcome = add([ 0, 1, 2 ], servings: 6).value! }.to refresh_the_list_of(household).exactly(:once)

    expect(outcome.added.map { |item| [ item.name, item.quantity, item.added_by ] })
      .to eq([ [ "Riz", "600 g", user ], [ "Tomates", "3", user ], [ "Sel, poivre", nil, user ] ])
    expect([ outcome.already, outcome.refused ]).to eq([ [], [] ])
    expect(household.shopping_items.listed.count).to eq(3)
  end

  it "leaves an article already to buy untouched and says so" do
    rice = create(:shopping_item, household:, name: "Riz", quantity: "1 kg", added_by: other)
    rice_before = rice.attributes

    outcome = add([ 0, 1 ]).value!

    expect(outcome.added.map(&:name)).to eq([ "Tomates" ])
    expect(outcome.already).to eq([ "riz" ])
    expect(rice.reload.attributes).to eq(rice_before)
  end

  it "leaves an article in the basket in the basket, with its quantity" do
    tomatoes = create(:shopping_item, :checked, household:, name: "Tomate", quantity: "5", checked_by: other)
    checked_at = tomatoes.checked_at

    outcome = add([ 1 ]).value!

    expect(outcome.added).to be_empty
    expect(outcome.already).to eq([ "tomates" ])
    expect(tomatoes.reload).to have_attributes(checked_at:, checked_by: other, quantity: "5", cleared_at: nil)
  end

  it "does not refresh the list when nothing was added" do
    create(:shopping_item, household:, name: "Riz")

    expect { add([ 0 ]) }.not_to refresh_the_list_of(household)
  end

  it "brings a cleared article back as new, with the quantity of the recipe" do
    rice = create(:shopping_item, :cleared, household:, name: "Riz", quantity: "1 kg")

    outcome = add([ 0 ], servings: 8).value!

    expect(outcome.added).to eq([ rice ])
    expect(rice.reload).to have_attributes(cleared_at: nil, checked_at: nil, quantity: "800 g", added_by: user)
  end

  it "reports a name the list refuses and adds the others, refreshing once" do
    long = create(:recipe, household:, servings: 4, ingredients: "2 #{'a' * 101}\n3 pommes")

    outcome = nil
    expect { outcome = add([ 0, 1 ], for_recipe: long).value! }.to refresh_the_list_of(household).exactly(:once)

    expect(outcome.added.map(&:name)).to eq([ "Pommes" ])
    expect(outcome.refused).to eq([ "a" * 101 ])
  end

  it "mixes new, already listed and cleared articles" do
    create(:shopping_item, household:, name: "Riz")
    create(:shopping_item, :cleared, household:, name: "Citron", quantity: "9")

    outcome = add([ 0, 1, 2, 3 ]).value!

    expect(outcome.added.map { |item| [ item.name, item.quantity ] })
      .to eq([ [ "Tomates", "2" ], [ "Sel, poivre", nil ], [ "Citron", "0,5" ] ])
    expect(outcome.already).to eq([ "riz" ])
  end

  it "adds an article once, with the first quantity, when two lines are the same article, saying nothing more" do
    twice = create(:recipe, household:, servings: 2, ingredients: "50 g de beurre\n10 g de beurre")

    outcome = add([ 0, 1 ], servings: 2, for_recipe: twice).value!

    expect(outcome.added.map { |item| [ item.name, item.quantity ] }).to eq([ [ "Beurre", "50 g" ] ])
    expect([ outcome.already, outcome.refused ]).to eq([ [], [] ])
    expect(household.shopping_items.count).to eq(1)
  end

  describe "when another member adds the same article at the same moment" do
    # The first look finds nothing; the other member's line is saved right after it.
    def concurrent_insert_before_saving(name: "Riz", quantity: "5 kg", validate: true)
      inserted = false
      allow(ShoppingItem).to receive(:lock).and_wrap_original do |original|
        original.call.tap do |relation|
          allow(relation).to receive(:find_or_initialize_by).and_wrap_original do |find, **attributes|
            find.call(**attributes).tap do |item|
              next unless item.new_record? && !inserted

              inserted = true
              create(:shopping_item, household:, name:, quantity:, added_by: other)
              allow(item).to receive(:save).and_wrap_original { |save| save.call(validate:) } unless validate
            end
          end
        end
      end
    end

    it "does not touch their line when the validation sees it, and reports it as already there" do
      concurrent_insert_before_saving

      outcome = add([ 0, 1 ]).value!

      theirs = household.shopping_items.find_by!(name: "Riz")
      expect(theirs).to have_attributes(quantity: "5 kg", added_by: other, checked_at: nil)
      expect(outcome.added.map(&:name)).to eq([ "Tomates" ])
      expect(outcome.already).to eq([ "riz" ])
    end

    it "survives the unique index failing, keeps the other ingredients and leaves their line as it is" do
      concurrent_insert_before_saving(validate: false)

      outcome = nil
      expect { outcome = add([ 0, 1 ]).value! }.not_to raise_error

      expect(household.shopping_items.find_by!(name: "Riz")).to have_attributes(quantity: "5 kg", added_by: other)
      expect(outcome.added.map(&:name)).to eq([ "Tomates" ])
      expect(outcome.already).to eq([ "riz" ])
    end

    it "does not count their line as added, so that undoing never removes it" do
      concurrent_insert_before_saving

      outcome = add([ 0 ]).value!

      expect(outcome.added).to be_empty
      expect(Recipes::RemoveFromShopping.new.call(household:, ids: outcome.added.map(&:id)).value!).to eq(0)
      expect(household.shopping_items.find_by(name: "Riz")).to be_present
    end
  end

  it "ignores unknown positions and repeats, and fails when nothing is left" do
    outcome = add([ 1, 1, 9, -1 ]).value!

    expect(outcome.added.map(&:name)).to eq([ "Tomates" ])
    expect(add([ 9 ]).failure).to eq([ :nothing_selected ])
    expect(add([]).failure).to eq([ :nothing_selected ])
  end

  it "never touches the list of another household" do
    other_list = create(:shopping_item, name: "Riz", quantity: "2 kg")

    outcome = add([ 0 ]).value!

    expect(outcome.added.map(&:name)).to eq([ "Riz" ])
    expect(other_list.reload.quantity).to eq("2 kg")
  end
end
