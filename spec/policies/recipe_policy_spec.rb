require "rails_helper"

RSpec.describe RecipePolicy do
  subject { described_class.new(user, recipe) }

  let(:household) { create(:household) }
  let(:recipe) { create(:recipe, household:) }
  let(:shared_actions) { [ :show, :new, :create, :edit, :update, :rate, :cook ] }

  context "for a manager of the household" do
    let(:user) { create(:household_member, household:, role: :manager).user }

    it { is_expected.to permit_actions(shared_actions + [ :destroy ]) }
  end

  context "for a member who did not add the recipe" do
    let(:user) { create(:household_member, household:, role: :member).user }

    it { is_expected.to permit_actions(shared_actions) }
    it { is_expected.to forbid_action(:destroy) }
  end

  context "for the member who added the recipe" do
    let(:user) { create(:household_member, household:, role: :member).user }
    let(:recipe) { create(:recipe, household:, created_by: user) }

    it { is_expected.to permit_actions(shared_actions + [ :destroy ]) }
  end

  context "for a guest of the household, even given everything" do
    let(:user) { create(:household_member, household:, role: :guest, guest_full_access: true).user }

    it { is_expected.to forbid_actions(shared_actions + [ :destroy ]) }
  end

  context "for a read-only guest of the household" do
    let(:user) { create(:household_member, household:, role: :guest, guest_read_only: true).user }

    it { is_expected.to forbid_actions(shared_actions + [ :destroy ]) }
  end

  context "for a user of another household" do
    let(:user) { create(:user, :with_household) }

    it { is_expected.to forbid_actions(shared_actions + [ :destroy ]) }
  end

  describe "Scope" do
    it "keeps the recipes of the households the user manages or lives in, never a guest's" do
      member = create(:household_member, household:, role: :member).user
      guest = create(:household_member, household:, role: :guest, guest_full_access: true).user
      create(:recipe)

      expect(described_class::Scope.new(member, Recipe).resolve).to eq([ recipe ])
      expect(described_class::Scope.new(guest, Recipe).resolve).to be_empty
      expect(described_class::Scope.new(nil, Recipe).resolve).to be_empty
    end
  end

  describe "index? on the class (the section Cuisine)" do
    it "is open to who manages or lives in at least one household, whichever is active" do
      member = create(:household_member, household:, role: :member).user
      guest_elsewhere = create(:user)
      create(:household_member, user: guest_elsewhere, household:, role: :guest)
      create(:household_member, user: guest_elsewhere, household: create(:household), role: :member)

      expect(described_class.new(member, Recipe).index?).to be(true)
      expect(described_class.new(guest_elsewhere, Recipe).index?).to be(true)
    end

    it "is closed to a user who is only a guest, or has no household, or is nobody" do
      guest = create(:household_member, household:, role: :guest, guest_full_access: true).user

      expect(described_class.new(guest, Recipe).index?).to be(false)
      expect(described_class.new(create(:user), Recipe).index?).to be(false)
      expect(described_class.new(nil, Recipe).index?).to be(false)
    end
  end

  describe "Scope#households" do
    it "gives the households where the user manages or lives in, never a guest's" do
      member = create(:household_member, household:, role: :member).user
      create(:household_member, user: member, household: create(:household), role: :guest)

      expect(described_class::Scope.new(member, Recipe).households).to eq([ household ])
    end
  end
end
