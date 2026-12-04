require "rails_helper"

# The accounts in the admin panel (ADR 0025): invited by sponsorship, admin and AI set, disabled and enabled again.
RSpec.describe "Admin users", type: :request do
  let(:admin) { create(:user, :with_household, name: "Léa", admin: true) }
  let(:marc) { create(:user, :with_household, name: "Marc", email: "marc@example.com") }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  it "is not there for anyone but an admin, a manager included" do
    get admin_root_path
    expect(response).to redirect_to(new_session_path)

    sign_in(create(:household_member, role: :manager).user)
    get admin_users_path
    expect(response).to have_http_status(:not_found)
    post admin_users_path, params: { user: { email: "x@example.com" } }
    expect(response).to have_http_status(:not_found)
    patch disable_admin_user_path(marc)
    expect(response).to have_http_status(:not_found)
    expect(marc.reload).not_to be_disabled
    get settings_path
    expect(response.body).not_to include(admin_root_path)
  end

  it "lists the accounts, linked from Réglages" do
    marc
    sign_in(admin)

    get settings_path
    expect(response.body).to include(admin_root_path)
    get admin_root_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include("marc@example.com", "Utilisateurs", "Invitations en attente")
  end

  it "invites someone by e-mailing a sponsorship link, and says why an address is refused" do
    sign_in(admin)

    post admin_users_path, params: { user: { email: "paul@example.com" } }
    expect(response).to redirect_to(admin_invitations_path)
    expect(Invitation.sponsorships.sole).to have_attributes(email: "paul@example.com", created_by: admin)
    expect(ActionMailer::Base.deliveries.last.to).to eq([ "paul@example.com" ])

    post admin_users_path, params: { user: { email: marc.email } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.text).to include("a déjà un compte")
    expect(Invitation.count).to eq(1)
  end

  it "sets admin and the AI, but never removes the admin's own role" do
    sign_in(admin)

    patch admin_user_path(marc), params: { user: { admin: "1", ai_enabled: "1", email: "autre@example.com" } }
    expect(marc.reload).to have_attributes(admin: true, ai_enabled: true, email: "marc@example.com")

    patch admin_user_path(admin), params: { user: { admin: "0", ai_enabled: "1" } }
    expect(admin.reload).to be_admin
  end

  it "disables an account: signed out everywhere, kept from signing in, its address taken; then enables it" do
    marc_session = create(:session, user: marc)
    create(:push_device, owner: marc_session)
    sign_in(admin)

    patch disable_admin_user_path(marc)
    expect(marc.reload).to be_disabled
    expect(marc.sessions).to be_empty
    expect(ApplicationPushDevice.count).to eq(0)
    expect(Invitations::Sponsor.new.call(created_by: admin, email: marc.email).failure.first).to eq(:invalid)

    patch disable_admin_user_path(admin)
    expect(admin.reload).not_to be_disabled

    patch enable_admin_user_path(marc)
    expect(marc.reload).not_to be_disabled
  end
end
