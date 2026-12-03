require "rails_helper"

RSpec.describe Invitations::Sponsor do
  let(:admin) { create(:user, name: "Léa", admin: true) }

  it "e-mails a link to create an account, without any household (ADR 0024)" do
    invitation = described_class.new.call(created_by: admin, email: " Marc@Example.com ").value!

    expect(invitation).to have_attributes(email: "marc@example.com", household_member: nil, created_by: admin)
    mail = ActionMailer::Base.deliveries.last
    expect(mail.to).to eq([ "marc@example.com" ])
    expect(mail.subject).to eq("Invitation à utiliser Easy Home")
    expect(mail.text_part.body.to_s).to include("Léa t'invite à utiliser Easy Home", "/invitations/#{invitation.token}")
    expect(Invitation.find_usable(invitation.token)).to eq(invitation)
  end

  it "refuses an address with an account, one with a link still usable, an invalid one" do
    create(:user, email: "lea@example.com")
    create(:invitation, :sponsorship, email: "marc@example.com")

    expect(described_class.new.call(created_by: admin, email: "lea@example.com").failure.last.errors[:email])
      .to eq([ "a déjà un compte" ])
    expect(described_class.new.call(created_by: admin, email: "marc@example.com").failure.last.errors[:email])
      .to eq([ "a déjà un lien en attente : renvoie-le plutôt" ])
    expect(described_class.new.call(created_by: admin, email: "pas-une-adresse").failure.first).to eq(:invalid)
    expect(Invitation.count).to eq(1)
  end

  it "keeps nothing when the e-mail does not leave" do
    allow(InvitationsMailer).to receive(:sponsor).and_raise(Net::SMTPServerBusy)

    expect(described_class.new.call(created_by: admin, email: "marc@example.com").failure.first).to eq(:not_sent)
    expect(Invitation.count).to eq(0)
  end
end
