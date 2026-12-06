require "rails_helper"

RSpec.describe ShoppingItemPolicy do
  subject { described_class.new(user, item) }

  let(:item) { create(:shopping_item) }
  let(:actions) { %i[index show create new update edit destroy check place clear] }

  context "for a member of the household" do
    let(:user) { create(:household_member, household: item.household, role: :member).user }

    it { is_expected.to permit_actions(actions) }
  end

  context "for a manager of the household" do
    let(:user) { create(:household_member, household: item.household, role: :manager).user }

    it { is_expected.to permit_actions(actions) }
  end

  context "for a guest of the household, even given everything" do
    let(:user) { create(:household_member, household: item.household, role: :guest, guest_full_access: true).user }

    it { is_expected.to forbid_actions(actions) }
  end

  context "for a guest given the shopping list, during their period" do
    let(:user) do
      create(:household_member, household: item.household, role: :guest, guest_shopping_access: true,
                                access_ends_on: Time.zone.today).user
    end

    it { is_expected.to permit_actions(actions) }
  end

  context "for a guest given the shopping list, after their period" do
    let(:user) do
      create(:household_member, household: item.household, role: :guest, guest_shopping_access: true,
                                access_ends_on: Time.zone.yesterday).user
    end

    it { is_expected.to forbid_actions(actions) }
  end

  context "for a user of another household" do
    let(:user) { create(:user, :with_household) }

    it { is_expected.to forbid_actions(actions) }
  end

  it "scopes to the households the user manages" do
    member = create(:household_member, household: item.household, role: :member).user
    guest = create(:household_member, household: item.household, role: :guest, guest_full_access: true).user
    create(:shopping_item)

    expect(described_class::Scope.new(member, ShoppingItem).resolve).to eq([ item ])
    expect(described_class::Scope.new(guest, ShoppingItem).resolve).to be_empty
  end
end
