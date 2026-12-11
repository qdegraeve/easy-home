require "rails_helper"

RSpec.describe "Sessions", type: :request do
  let!(:user) { create(:user) }

  describe "GET /session/new" do
    it "renders the sign in form in French" do
      get new_session_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Se connecter")
    end
  end

  describe "POST /session" do
    it "signs the user in with valid credentials" do
      post session_path, params: { email: user.email, password: "passwordpassword" }

      expect(response).to redirect_to(root_url)
      expect(user.sessions.count).to eq(1)
    end

    it "leads to the page asked for when signed out, not to one only prefetched" do
      get settings_path
      get edit_account_path, headers: { "X-Sec-Purpose" => "prefetch" }
      post session_path, params: { email: user.email, password: "passwordpassword" }

      expect(response).to redirect_to(settings_url)
    end

    it "redirects back with a French alert on invalid credentials" do
      post session_path, params: { email: user.email, password: "wrong" }

      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq("Adresse e-mail ou mot de passe incorrect.")
    end
  end

  describe "a disabled account (ADR 0025)" do
    it "cannot sign in, and its open session no longer counts" do
      post session_path, params: { email: user.email, password: "passwordpassword" }
      user.update!(disabled_at: Time.current)

      get settings_path
      expect(response).to redirect_to(new_session_path)

      post session_path, params: { email: user.email, password: "passwordpassword" }
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq("Ce compte est désactivé.")
    end
  end

  describe "DELETE /session" do
    it "signs the user out" do
      post session_path, params: { email: user.email, password: "passwordpassword" }

      delete session_path

      expect(response).to redirect_to(new_session_path)
      expect(user.sessions.count).to eq(0)
    end

    it "goes back to a page of the site only" do
      post session_path, params: { email: user.email, password: "passwordpassword" }
      delete session_path, params: { return_to: "//evil.example.com" }
      expect(response).to redirect_to(new_session_path)

      post session_path, params: { email: user.email, password: "passwordpassword" }
      delete session_path, params: { return_to: "/invitations/abc" }
      expect(response).to redirect_to("/invitations/abc")
    end
  end
end
