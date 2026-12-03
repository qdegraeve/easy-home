require "rails_helper"

RSpec.describe SponsorshipPolicy do
  subject { described_class.new(user, invitation) }

  let(:invitation) { create(:invitation, :sponsorship) }

  context "for an admin" do
    let(:user) { create(:user, admin: true) }

    it { is_expected.to permit_actions(%i[index create renew destroy]) }

    it "neither renews nor cancels a link used, nor an invitation to a household" do
      invitation.update!(accepted_at: Time.current)

      expect(described_class.new(user, invitation)).to forbid_actions(%i[renew destroy])
      expect(described_class.new(user, create(:invitation))).to forbid_actions(%i[renew destroy])
      expect(described_class::Scope.new(user, Invitation).resolve).to eq([ invitation ])
    end
  end

  context "for another user, even a manager" do
    let(:user) { create(:household_member, role: :manager).user }

    it { is_expected.to forbid_actions(%i[index create renew destroy]) }

    it "sees no sponsorship" do
      expect(described_class::Scope.new(user, Invitation).resolve).to be_empty
    end
  end
end
