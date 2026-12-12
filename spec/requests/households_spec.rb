require "rails_helper"

RSpec.describe "Households", type: :request do
  let(:user) { create(:user) }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  describe "GET /households" do
    it "lists only the user's households, with the user's role in each" do
      create(:household_member, user:, role: :guest, household: create(:household, name: "Ma maison"))
      create(:household, name: "Foyer d'un autre")
      sign_in(user)

      get households_path

      expect(response.parsed_body.text.squish).to include("Ma maison Invité")
      expect(response.body).not_to include("Foyer d&#39;un autre")
    end
  end

  describe "GET /households/new" do
    it "lets a user without a household sign out" do
      sign_in(user)

      get new_household_path

      expect(response.parsed_body.at_css("form[action='#{session_path}']")).to be_present
    end
  end

  describe "POST /households" do
    it "creates the household and makes it the current one" do
      create(:household_member, user:, household: create(:household, name: "Appartement"))
      sign_in(user)

      post households_path, params: { household: { name: "Zébu" } }

      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(response.body).to include("Foyer « Zébu » créé.")
      expect(response.body).not_to include("Appartement")
    end

    it "re-renders the form when the name is missing" do
      sign_in(user)

      post households_path, params: { household: { name: "" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Nom du foyer doit être rempli(e)")
    end
  end

  describe "POST /households/:household_id/selection" do
    it "switches the current household" do
      create(:household_member, user:, household: create(:household, name: "Appartement"))
      other = create(:household_member, user:, household: create(:household, name: "Zébu")).household
      sign_in(user)

      post household_selection_path(other)

      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(response.body).to include("Zébu")
    end

    it "does not let a user select a household they do not belong to" do
      sign_in(user)

      post household_selection_path(create(:household))

      expect(response).to have_http_status(:not_found)
    end
  end
end
