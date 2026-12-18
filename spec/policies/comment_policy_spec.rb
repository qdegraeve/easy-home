require "rails_helper"

RSpec.describe CommentPolicy do
  subject { described_class.new(user, comment) }

  let(:household) { create(:household) }
  let(:plant) { create(:plant, household:) }
  let(:writer) { create(:household_member, household:, role: :member).user }
  let(:comment) { create(:comment, plant:, author: writer) }

  def member(role, **attributes)
    create(:household_member, household:, role:, **attributes)
  end

  def open_plant_to(guest)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{plant.id}" ] })
    guest.user
  end

  context "for its author" do
    let(:user) { writer }

    it { is_expected.to permit_actions(%i[show create update destroy]) }
  end

  context "for another member" do
    let(:user) { member(:member).user }

    it { is_expected.to permit_actions(%i[show create]) }
    it { is_expected.to forbid_actions(%i[update destroy]) }
  end

  context "for a manager" do
    let(:user) { member(:manager).user }

    it { is_expected.to permit_actions(%i[show create destroy]) }
    it { is_expected.to forbid_action(:update) }
  end

  context "for a guest to whom the plant is opened" do
    let(:guest) { member(:guest) }
    let(:user) { guest.user }

    before { open_plant_to(guest) }

    it { is_expected.to permit_actions(%i[show create]) }
    it { is_expected.to forbid_actions(%i[update destroy]) }

    context "on their own comment" do
      let(:comment) { create(:comment, plant:, author: user) }

      it { is_expected.to permit_actions(%i[show create update destroy]) }
    end

    context "read only (ADR 0024)" do
      before { guest.update!(guest_read_only: true) }

      it { is_expected.to permit_action(:show) }
      it { is_expected.to forbid_actions(%i[create update destroy]) }

      context "on their own comment, written while they could" do
        let(:comment) { create(:comment, plant:, author: user) }

        it { is_expected.to permit_action(:show) }
        it { is_expected.to forbid_actions(%i[update destroy]) }
      end
    end

    context "after their period" do
      before { guest.update!(access_ends_on: Time.zone.yesterday) }

      it { is_expected.to forbid_actions(%i[show create update destroy]) }
    end
  end

  context "for a guest to whom the plant is not opened" do
    let(:user) { member(:guest).user }

    it { is_expected.to forbid_actions(%i[show create update destroy]) }
  end

  context "for a user of another household" do
    let(:user) { create(:user, :with_household) }

    it { is_expected.to forbid_actions(%i[show create update destroy]) }
  end

  context "on an archived plant" do
    let(:user) { writer }

    before { plant.update!(archived_at: Time.current) }

    it { is_expected.to forbid_action(:create) }
    it { is_expected.to permit_actions(%i[show update destroy]) }
  end

  context "on a task of the house opened to a guest" do
    let(:bins) { create(:task, household:, subject: nil, template_key: nil) }
    let(:comment) { create(:comment, subject: bins, task: bins, author: writer) }
    let(:user) do
      guest = member(:guest)
      Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Household:#{household.id}" ] })
      guest.user
    end

    it { is_expected.to permit_actions(%i[show create]) }
  end

  describe "on the notes of a recipe (ADR 0031)" do
    subject { described_class.new(user, note) }

    let(:recipe) { create(:recipe, household:) }
    let(:note) { create(:comment, subject: recipe, author: writer) }

    context "for its author" do
      let(:user) { writer }

      it { is_expected.to permit_actions(%i[show create update destroy]) }
    end

    context "for another member" do
      let(:user) { member(:member).user }

      it { is_expected.to permit_actions(%i[show create]) }
      it { is_expected.to forbid_actions(%i[update destroy]) }
    end

    context "for a manager" do
      let(:user) { member(:manager).user }

      it { is_expected.to permit_actions(%i[show create destroy]) }
      it { is_expected.to forbid_action(:update) }
    end

    context "for a guest, even given everything" do
      let(:user) { member(:guest, guest_full_access: true).user }

      it { is_expected.to forbid_actions(%i[show create update destroy]) }
    end

    context "for a read-only guest" do
      let(:user) { member(:guest, guest_read_only: true).user }

      it { is_expected.to forbid_actions(%i[show create update destroy]) }
    end

    context "for a guest given the kitchen" do
      let(:user) { member(:guest, guest_kitchen_access: true).user }

      it { is_expected.to permit_actions(%i[show create]) }
      it { is_expected.to forbid_actions(%i[update destroy]) }

      it "edits and deletes their own notes" do
        own = create(:comment, subject: recipe, author: user)

        expect(described_class.new(user, own)).to permit_actions(%i[show update destroy])
      end

      it "sees the notes of the recipes of the household in the scope, not those of other kitchens" do
        elsewhere = create(:comment, subject: create(:recipe), author: create(:user))

        resolved = described_class::Scope.new(user, Comment).resolve
        expect(resolved).to include(note)
        expect(resolved).not_to include(elsewhere)
      end
    end

    context "for a read-only guest given the kitchen" do
      let(:user) { member(:guest, guest_kitchen_access: true, guest_read_only: true).user }

      it { is_expected.to permit_action(:show) }
      it { is_expected.to forbid_actions(%i[create update destroy]) }

      it "keeps their own notes, read only" do
        own = create(:comment, subject: recipe, author: user)

        expect(described_class.new(user, own)).to permit_action(:show)
        expect(described_class.new(user, own)).to forbid_actions(%i[update destroy])
      end
    end

    context "for a user of another household" do
      let(:user) { create(:user, :with_household) }

      it { is_expected.to forbid_actions(%i[show create update destroy]) }
    end

    it "shows the notes to the members of the household and to nobody else" do
      guest = member(:guest, guest_full_access: true).user

      expect(described_class::Scope.new(writer, Comment).resolve).to include(note)
      expect(described_class::Scope.new(guest, Comment).resolve).not_to include(note)
    end
  end

  describe "scope" do
    def visible_to(user)
      described_class::Scope.new(user, Comment).resolve
    end

    it "shows a member the comments of their household, and a guest those of what is opened to them" do
      equipment_comment = create(:comment, subject: create(:equipment, household:))
      bins = create(:task, household:, subject: nil, template_key: nil)
      bins_comment = create(:comment, subject: bins, task: bins)
      elsewhere = create(:comment)
      guest = open_plant_to(member(:guest))

      expect(visible_to(writer)).to contain_exactly(comment, equipment_comment, bins_comment)
      expect(visible_to(guest)).to contain_exactly(comment)
      expect(visible_to(elsewhere.author)).to be_empty
      expect(visible_to(nil)).to be_empty
    end
  end
end
