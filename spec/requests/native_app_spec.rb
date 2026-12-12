require "rails_helper"

# In the Android app (Hotwire Native user agent), the pages are the whole screen: nothing native around them (ADR 0014).
RSpec.describe "Pages in the Android app", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:plant) { create(:plant, :watered, household: user.households.sole, name: "Citronnier") }
  let(:in_app) { { "User-Agent" => "Mozilla/5.0 (Linux; Android 17) Hotwire Native Android; Turbo Native Android" } }

  before { post session_path, params: { email: user.email, password: "passwordpassword" } }

  it "shows the same banner in the app as in a browser: the wall, the way back" do
    pages = {
      today_path => "Le mur",
      plant_path(plant) => "← Plantes",
      edit_plant_path(plant) => "← Citronnier",
      edit_notification_settings_path => "← Réglages"
    }

    pages.each do |path, label|
      get path, headers: in_app
      expect(response.body).to include(label), path
    end
  end

  # The back gesture of the phone (BackComponent), which knows where the page was opened from.
  it "lets the app handle the way back" do
    get plant_path(plant), headers: in_app

    back = response.parsed_body.at_css("header a[title='← Plantes']")
    expect(back["data-controller"]).to eq("bridge--back back")
    expect(back["data-action"]).to eq("bridge--back#back back#back")
  end

  it "shows the account links on the first household form, the only page of a user without household" do
    other = create(:user)
    post session_path, params: { email: other.email, password: "passwordpassword" }

    get new_household_path, headers: in_app

    expect(response.parsed_body.at_css("nav[aria-label=Compte]").text).to include("Notifications", "Se déconnecter")
  end

  it "deletes a plant in place of its page, so that \"back\" never shows it again in the app" do
    get plant_path(plant), headers: in_app
    delete_form = response.parsed_body.at_css("form[action='#{plant_path(plant)}'][data-turbo-confirm]")
    expect(delete_form["data-turbo-action"]).to eq("replace")

    delete plant_path(plant), headers: in_app
    expect(response).to redirect_to(plants_path)
  end
end
