require "rails_helper"

RSpec.describe Invitations::AcceptSponsorship do
  let(:invitation) { create(:invitation, :sponsorship, email: "marc@example.com") }
  let(:account) { { name: "Marc", password: "passwordpassword", password_confirmation: "passwordpassword" } }

  it "creates the account of the address sponsored, with no household, and uses the link (ADR 0024)" do
    user = described_class.new.call(token: invitation.token, account: account.merge(email: "autre@example.com")).value!

    expect(user).to have_attributes(email: "marc@example.com", name: "Marc", admin: false, ai_enabled: false)
    expect(user.household_members).to be_empty
    expect(invitation.reload.accepted_at).to be_present
    expect(described_class.new.call(token: invitation.token, account:).failure).to eq([ :unusable ])
  end

  it "keeps the link usable on an invalid account" do
    result = described_class.new.call(token: invitation.token, account: account.merge(password_confirmation: "x"))

    expect(result.failure.first).to eq(:invalid_account)
    expect(Invitation.find_usable(invitation.token)).to eq(invitation)
  end

  it "takes no invitation to a household, which Invitations::Accept takes" do
    household_invitation = create(:invitation)

    expect(described_class.new.call(token: household_invitation.token, account:).failure).to eq([ :unusable ])
    expect(Invitations::Accept.new.call(token: invitation.token, account:).failure).to eq([ :unusable ])
  end
end
