require "rails_helper"

# Sponsorship (ADR 0024): an admin e-mails a link that creates an account, for its person's own household.
RSpec.describe "Sponsorships", type: :request do
  let(:admin) { create(:user, :with_household, admin: true) }
  let(:account) { { name: "Marc", password: "une phrase de passe", password_confirmation: "une phrase de passe" } }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  it "is for the admins only, a manager included" do
    sign_in(create(:household_member, role: :manager).user)
    get edit_account_path
    expect(response.body).not_to include(sponsorships_path)

    get sponsorships_path
    expect(response).to have_http_status(:forbidden)
    post sponsorships_path, params: { invitation: { email: "marc@example.com" } }
    expect(response).to have_http_status(:forbidden)
    expect(Invitation.count).to eq(0)
  end

  it "sends a link, lists it, sends it again and cancels it" do
    sign_in(admin)
    get edit_account_path
    expect(response.body).to include(sponsorships_path)

    post sponsorships_path, params: { invitation: { email: "marc@example.com" } }
    expect(response).to redirect_to(sponsorships_path)
    invitation = Invitation.sponsorships.sole
    first_digest = invitation.token_digest

    get sponsorships_path
    expect(response.parsed_body.text).to include("marc@example.com", "Lien valable jusqu'au")

    post sponsorship_resend_path(invitation)
    expect(invitation.reload.token_digest).not_to eq(first_digest)
    expect(ActionMailer::Base.deliveries.size).to eq(2)

    delete sponsorship_path(invitation)
    expect(Invitation.exists?(invitation.id)).to be(false)
  end

  it "shows why an address is refused, without sending anything" do
    sign_in(admin)

    post sponsorships_path, params: { invitation: { email: admin.email } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("a déjà un compte")
    expect(ActionMailer::Base.deliveries).to be_empty
  end

  it "may not cancel an invitation to a household through this page" do
    sign_in(admin)
    household_invitation = create(:invitation)

    delete sponsorship_path(household_invitation)

    expect(response).to have_http_status(:not_found)
    expect(Invitation.exists?(household_invitation.id)).to be(true)
  end

  describe "the link" do
    let(:invitation) { create(:invitation, :sponsorship, created_by: admin, email: "marc@example.com") }

    it "creates the account of the address sponsored, signed in, then asks to create a household" do
      get invitation_path(invitation.token)
      expect(response.parsed_body.text.squish).to include("t'invite à utiliser Easy Home", "E-mail marc@example.com")

      post invitation_acceptance_path(invitation.token), params: { user: account.merge(email: "autre@example.com") }

      expect(response).to redirect_to(new_household_path)
      follow_redirect!
      expect(response.body).to include("Bienvenue ! Crée ton foyer pour commencer.")
      expect(User.find_by(email: "marc@example.com").household_members).to be_empty
      expect(User.exists?(email: "autre@example.com")).to be(false)
    end

    it "shows the form again on a weak password, link still usable" do
      post invitation_acceptance_path(invitation.token), params: { user: account.merge(password_confirmation: "x") }

      expect(response).to have_http_status(:unprocessable_content)
      expect(Invitation.find_usable(invitation.token)).to eq(invitation)
    end

    it "asks someone signed in with another account to sign out, then comes back to the link, unused" do
      sign_in(create(:user))

      get invitation_path(invitation.token)
      expect(response.parsed_body.text).to include("Ce lien est pour marc@example.com, pas pour ce compte.")
      expect(response.body).not_to include("Tu as déjà un compte.")
      post invitation_acceptance_path(invitation.token)
      expect(response).to redirect_to(invitation_path(invitation.token))

      delete session_path, params: { return_to: invitation_path(invitation.token) }
      expect(response).to redirect_to(invitation_path(invitation.token))
      follow_redirect!
      expect(response.parsed_body.text).to include("Créer ton compte")
      expect(Invitation.find_usable(invitation.token)).to eq(invitation)
    end

    it "tells someone signed in with this address they have an account" do
      user = create(:user, email: "marc@example.com")
      invitation
      sign_in(user)

      get invitation_path(invitation.token)

      expect(response.body).to include("Tu as déjà un compte.")
    end
  end
end
