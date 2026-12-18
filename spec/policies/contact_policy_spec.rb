require "rails_helper"

RSpec.describe ContactPolicy do
  subject { described_class.new(user, contact) }

  let(:contact) { create(:contact) }
  let(:actions) { %i[show create new update edit destroy] }

  context "for a manager of the household" do
    let(:user) { create(:household_member, household: contact.household, role: :manager).user }

    it { is_expected.to permit_actions(actions) }
  end

  context "for a member of the household" do
    let(:user) { create(:household_member, household: contact.household, role: :member).user }

    it { is_expected.to permit_actions(actions) }
  end

  context "for a guest of the household, even given everything" do
    let(:user) { create(:household_member, household: contact.household, role: :guest, guest_full_access: true).user }

    it { is_expected.to forbid_actions(actions) }
  end

  context "for a user of another household" do
    let(:user) { create(:user, :with_household) }

    it { is_expected.to forbid_actions(actions) }
  end

  describe "Scope" do
    it "keeps the addresses of the households the user manages or lives in, never a guest's" do
      member = create(:household_member, household: contact.household, role: :member).user
      guest = create(:household_member, household: contact.household, role: :guest, guest_full_access: true).user
      create(:contact)

      expect(described_class::Scope.new(member, Contact).resolve).to eq([ contact ])
      expect(described_class::Scope.new(guest, Contact).resolve).to be_empty
      expect(described_class::Scope.new(nil, Contact).resolve).to be_empty
    end
  end

  describe "index?" do
    it "is for who lives in at least one household, whichever is active, never a guest everywhere" do
      member = create(:household_member, household: contact.household, role: :member).user
      mixed = create(:household_member, household: contact.household, role: :guest).user
      create(:household_member, user: mixed, role: :manager)
      guest = create(:household_member, household: contact.household, role: :guest).user

      expect(described_class.new(member, Contact)).to permit_action(:index)
      expect(described_class.new(mixed, Contact)).to permit_action(:index)
      expect(described_class.new(guest, Contact)).to forbid_action(:index)
      expect(described_class.new(nil, Contact)).to forbid_action(:index)
    end
  end
end
