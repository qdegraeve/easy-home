require "rails_helper"

RSpec.describe Shopping::CheckItem do
  let(:user) { create(:user) }

  it "puts the article in the basket, by whom, and refreshes the list of the household" do
    item = create(:shopping_item)

    expect { described_class.new.call(item:, user:) }.to refresh_the_list_of(item.household)
    expect(item.reload).to have_attributes(checked_at: be_present, checked_by: user)
  end

  it "keeps who checked it first when it is checked again from another phone" do
    first = create(:user)
    item = create(:shopping_item, checked_at: 1.minute.ago, checked_by: first)

    described_class.new.call(item:, user:)

    expect(item.reload.checked_by).to eq(first)
  end
end
