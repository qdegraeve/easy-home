require "rails_helper"

RSpec.describe StorePolicy do
  subject { described_class.new(user, store) }

  let(:store) { create(:store) }
  let(:actions) { %i[index show create new update edit destroy] }

  context "for a member of the household" do
    let(:user) { create(:household_member, household: store.household, role: :member).user }

    it { is_expected.to permit_actions(actions) }
  end

  context "for a guest of the household, even given everything" do
    let(:user) { create(:household_member, household: store.household, role: :guest, guest_full_access: true).user }

    it { is_expected.to forbid_actions(actions) }
  end

  context "for a user of another household" do
    let(:user) { create(:user, :with_household) }

    it { is_expected.to forbid_actions(actions) }
  end

  it "scopes to the households the user manages" do
    member = create(:household_member, household: store.household, role: :member).user
    create(:store)

    expect(described_class::Scope.new(member, Store).resolve).to eq([ store ])
  end
end
