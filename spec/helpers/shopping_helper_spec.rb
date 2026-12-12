require "rails_helper"

RSpec.describe ShoppingHelper, type: :helper do
  it "gives the inks in turn in the order the stores were created, the first again after the sixth" do
    stores = [ 7, 2, 1, 3, 4, 5, 6 ].map { |id| build_stubbed(:store, id:) }

    expect(stores.map { |store| helper.store_ink(store, stores) })
      .to eq([ :yellow, :green, :yellow, :pink, :sky, :orange, :lilac ])
    expect(helper.store_ink(nil, stores)).to eq(:cream)
  end

  it "shows every store without a chip chosen, else that store and N'importe où" do
    supermarket, pharmacy = build_stubbed(:store), build_stubbed(:store)

    expect([ supermarket, pharmacy, nil ].map { |store| helper.store_shown?(store, nil) }).to eq([ true, true, true ])
    expect([ supermarket, pharmacy, nil ].map { |store| helper.store_shown?(store, pharmacy) })
      .to eq([ false, true, true ])
  end
end
