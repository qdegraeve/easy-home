require "rails_helper"

RSpec.describe "Settings", type: :request do
  it "shows the account, the preferences and signing out" do
    user = create(:user, :with_household, email: "moi@example.com")
    post session_path, params: { email: user.email, password: "passwordpassword" }

    get settings_path

    expect(response.parsed_body.text.squish).to include("moi@example.com", "Notifications", "Mes foyers")
    sign_out = response.parsed_body.at_css("form[action='#{session_path}']")
    expect(sign_out["data-turbo-confirm"]).to eq("Se déconnecter ?")
  end

  it "links the address of the house for a member, not for a guest" do
    household = create(:household)
    member = create(:household_member, household:, role: :member).user
    post session_path, params: { email: member.email, password: "passwordpassword" }
    get settings_path
    expect(response.parsed_body.at_css("a[href='#{edit_household_path(household)}']").text.squish)
      .to start_with("Adresse de la maison")

    delete session_path
    guest = create(:household_member, household:, role: :guest).user
    post session_path, params: { email: guest.email, password: "passwordpassword" }
    get settings_path
    expect(response.body).not_to include(edit_household_path(household))
  end

  it "shows the page in the theme kept on the phone, that of the phone itself by default" do
    get new_session_path
    expect(response.parsed_body.at_css("html")["data-theme"]).to eq("auto")

    cookies[:theme] = "night"
    get new_session_path
    expect(response.parsed_body.at_css("html")["data-theme"]).to eq("night")

    cookies[:theme] = "anything else"
    get new_session_path
    expect(response.parsed_body.at_css("html")["data-theme"]).to eq("auto")
  end

  it "asks a visitor to sign in" do
    get settings_path

    expect(response).to redirect_to(new_session_path)
  end
end
