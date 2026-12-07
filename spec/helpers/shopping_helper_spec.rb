require "rails_helper"

RSpec.describe ShoppingHelper, type: :helper do
  it "gives the tints in turn in the order the stores were created, the first again after the sixth" do
    stores = [ 7, 2, 1, 3, 4, 5, 6 ].map { |id| build_stubbed(:store, id:) }

    expect(stores.map { |store| helper.store_tint_class(store, stores) })
      .to eq([ "bg-store-1", "bg-store-2", "bg-store-1", "bg-store-3", "bg-store-4", "bg-store-5", "bg-store-6" ])
    expect(helper.store_tint_class(nil, stores)).to eq("bg-surface")
  end

  it "shows every store without a chip chosen, else that store and N'importe où" do
    supermarket, pharmacy = build_stubbed(:store), build_stubbed(:store)

    expect([ supermarket, pharmacy, nil ].map { |store| helper.store_shown?(store, nil) }).to eq([ true, true, true ])
    expect([ supermarket, pharmacy, nil ].map { |store| helper.store_shown?(store, pharmacy) })
      .to eq([ false, true, true ])
  end
end
