require "rails_helper"

RSpec.describe ShoppingHelper, type: :helper do
  it "gives the tints in turn, again from the first after the sixth, and none to no store" do
    stores = Array.new(7) { Store.new }

    expect(stores.map { |store| helper.store_tint_class(store, stores) })
      .to eq([ "bg-store-1", "bg-store-2", "bg-store-3", "bg-store-4", "bg-store-5", "bg-store-6", "bg-store-1" ])
    expect(helper.store_tint_class(nil, stores)).to eq("bg-surface")
  end
end
