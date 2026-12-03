require "rails_helper"

RSpec.describe TaskPolicy do
  subject { described_class.new(user, task) }

  let(:plant) { create(:plant) }
  let(:task) { create(:task, household: plant.household, subject: plant, template_key: nil) }

  context "for a member of the household" do
    let(:user) { create(:household_member, household: plant.household, role: :member).user }

    it { is_expected.to permit_actions(%i[show create update destroy]) }

    context "when the plant is archived" do
      before { plant.update!(archived_at: Time.current) }

      it { is_expected.to forbid_actions(%i[create update]) }
      it { is_expected.to permit_actions(%i[show destroy]) }
    end

    context "on the watering task (set up from the plant)" do
      let(:task) { create(:task, household: plant.household, subject: plant) }

      it { is_expected.to permit_actions(%i[show create]) }
      it { is_expected.to forbid_actions(%i[update destroy]) }
    end
  end

  context "for a guest of the household" do
    let(:user) { create(:household_member, household: plant.household, role: :guest).user }

    it { is_expected.to forbid_actions(%i[show create update destroy]) }
  end

  context "for a guest to whom the plant is opened" do
    let(:guest) { create(:household_member, household: plant.household, role: :guest) }
    let(:user) { guest.user }

    before { Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{plant.id}" ] }) }

    it { is_expected.to permit_actions(%i[show record_done]) }
    it { is_expected.to forbid_actions(%i[create update destroy]) }

    context "read only (ADR 0024)" do
      before { guest.update!(guest_read_only: true) }

      it { is_expected.to permit_action(:show) }
      it { is_expected.to forbid_actions(%i[record_done create update destroy]) }
    end
  end

  context "for a user of another household" do
    let(:user) { create(:user, :with_household) }

    it { is_expected.to forbid_actions(%i[show create update destroy]) }
  end

  context "on a task of the house (no subject)" do
    let(:task) { create(:task, household: plant.household, subject: nil, template_key: nil) }

    context "for a member" do
      let(:user) { create(:household_member, household: plant.household, role: :member).user }

      it { is_expected.to permit_actions(%i[show create update destroy]) }
    end

    context "for a guest" do
      let(:user) { create(:household_member, household: plant.household, role: :guest).user }

      it { is_expected.to forbid_actions(%i[show create update destroy]) }
    end

    context "for a user of another household" do
      let(:user) { create(:user, :with_household) }

      it { is_expected.to forbid_actions(%i[show create update destroy]) }
    end
  end

  describe "Scope" do
    it "only returns tasks of households where the user is not a guest" do
      user = create(:household_member, household: plant.household, role: :manager).user
      other = create(:task)
      create(:household_member, user:, household: other.household, role: :guest)

      expect(described_class::Scope.new(user, Task).resolve).to contain_exactly(task)
    end
  end
end
