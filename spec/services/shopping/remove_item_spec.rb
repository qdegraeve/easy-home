require "rails_helper"

RSpec.describe Shopping::RemoveItem do
  it "takes the article out of the list and refreshes the list of the household" do
    item = create(:shopping_item)

    expect { described_class.new.call(item:) }.to refresh_the_list_of(item.household)
    expect(ShoppingItem.exists?(item.id)).to be(false)
  end
end
