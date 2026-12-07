require "rails_helper"

RSpec.describe "Shopping store services" do
  let(:household) { create(:household) }

  describe Shopping::SaveStore do
    it "adds a store and refreshes the list, refuses the name of another one of the household" do
      store = Store.new(household:)

      expect { described_class.new.call(store:, params: { name: "Leclerc" }) }.to refresh_the_list_of(household)
      result = described_class.new.call(store: Store.new(household:), params: { name: "LECLERC" })
      expect(result.failure).to match([ :invalid, an_instance_of(Store) ])
      expect(result.failure.last.errors.full_messages).to eq([ "Nom du magasin est déjà celui d'un autre magasin" ])
    end

    it "refuses the name taken by another member at the same instant, the index seeing it first" do
      create(:store, household:, name: "Leclerc")
      store = Store.new(household:)
      allow(store).to receive(:valid?).and_return(true)

      result = described_class.new.call(store:, params: { name: "Leclerc" })

      expect(result.failure.last.errors.of_kind?(:name, :taken)).to be(true)
    end
  end

  describe Shopping::RemoveStore do
    it "deletes a store, its articles staying in the list, and refreshes it" do
      store = create(:store, household:)
      item = create(:shopping_item, household:, store:)

      expect { described_class.new.call(store:) }.to refresh_the_list_of(household)
      expect(item.reload.store).to be_nil
    end
  end

  describe Shopping::PlaceItem do
    it "puts an article in a store, or back N'importe où, and refreshes the list" do
      store = create(:store, household:)
      item = create(:shopping_item, household:)

      expect { described_class.new.call(item:, store:) }.to refresh_the_list_of(household)
      expect(item.reload.store).to eq(store)
      described_class.new.call(item:, store: nil)
      expect(item.reload.store).to be_nil
    end

    it "refuses a store deleted meanwhile by another member, the article staying where it was" do
      store = create(:store, household:)
      item = create(:shopping_item, household:)
      Store.where(id: store.id).delete_all

      expect(described_class.new.call(item:, store:)).to be_failure
      expect(item.reload.store_id).to be_nil
    end
  end
end
