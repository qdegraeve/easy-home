require "rails_helper"

RSpec.describe Shopping::UncheckItem do
  it "takes the article out of the basket and refreshes the list of the household" do
    item = create(:shopping_item, :checked, checked_by: create(:user))

    expect { described_class.new.call(item:) }.to refresh_the_list_of(item.household)
    expect(item.reload).to have_attributes(checked_at: nil, checked_by: nil)
  end
end
