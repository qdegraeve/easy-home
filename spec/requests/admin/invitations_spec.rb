require "rails_helper"

# The sponsorships not used yet in the admin panel (ADR 0024, 0025): sent again, cancelled. Not the invitations to a
# household, managed by its managers.
RSpec.describe "Admin invitations", type: :request do
  let(:admin) { create(:user, :with_household, admin: true) }
  let!(:sponsorship) { create(:invitation, :sponsorship, email: "paul@example.com") }
  let!(:household_invitation) { create(:invitation, email: "lea@example.com") }

  before { post session_path, params: { email: admin.email, password: "passwordpassword" } }

  it "lists the sponsorships still usable only" do
    create(:invitation, :sponsorship, email: "used@example.com", accepted_at: Time.current)

    get admin_invitations_path

    expect(response.parsed_body.text).to include("paul@example.com")
    expect(response.parsed_body.text).not_to include("lea@example.com", "used@example.com")
  end

  it "sends one again with a new link, and cancels it" do
    digest = sponsorship.token_digest

    post resend_admin_invitation_path(sponsorship)
    expect(response).to redirect_to(admin_invitations_path)
    expect(sponsorship.reload.token_digest).not_to eq(digest)
    expect(ActionMailer::Base.deliveries.last.to).to eq([ "paul@example.com" ])

    delete admin_invitation_path(sponsorship)
    expect(Invitation.exists?(sponsorship.id)).to be(false)
  end

  it "touches no invitation to a household" do
    delete admin_invitation_path(household_invitation)

    expect(response).to have_http_status(:not_found)
    expect(Invitation.exists?(household_invitation.id)).to be(true)
  end
end
