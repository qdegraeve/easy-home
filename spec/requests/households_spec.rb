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

    context "with a return_to" do
      let!(:own) { create(:household_member, user:, household: create(:household, name: "Case")).household }
      let!(:other) { create(:household_member, user:, household: create(:household, name: "Zébu")).household }

      before { sign_in(user) }

      it "lands on the same section of the new household" do
        post household_selection_path(other), params: { return_to: "/agenda?week=2026-12-07" }

        expect(response).to redirect_to(agenda_path)
      end

      it "stays on the wall when asked from the wall" do
        post household_selection_path(other), params: { return_to: "/" }

        expect(response).to redirect_to(root_path)
      end

      it "lands on Aujourd'hui when the section is not visible for the new household" do
        guest_household = create(:household, name: "Zèbre")
        create(:household_member, user:, role: :guest, household: guest_household)

        post household_selection_path(guest_household), params: { return_to: "/plants" }

        expect(response).to redirect_to(today_path)
      end

      it "ignores an external or protocol-relative path, and lands on the wall" do
        [ "https://evil.example/agenda", "//evil.example/agenda", "agenda", "" ].each do |return_to|
          post household_selection_path(other), params: { return_to: }

          expect(response).to redirect_to(root_path)
        end
      end

      it "lands on Aujourd'hui for an unknown path" do
        post household_selection_path(other), params: { return_to: "/nowhere/at/all" }

        expect(response).to redirect_to(today_path)
      end

      it "lands on Aujourd'hui for a page that belongs to no place" do
        post household_selection_path(other), params: { return_to: "/settings" }

        expect(response).to redirect_to(today_path)
      end

      it "does not select a household outside the scope, whatever the return_to" do
        post household_selection_path(create(:household)), params: { return_to: "/agenda" }

        expect(response).to have_http_status(:not_found)
      end
    end

    it "does not switch on a prefetch request" do
      create(:household_member, user:, household: create(:household, name: "Appartement"))
      other = create(:household_member, user:, household: create(:household, name: "Zébu")).household
      sign_in(user)

      post household_selection_path(other), headers: { "X-Sec-Purpose" => "prefetch" }
      get today_path

      expect(response.body).to include("Appartement")
      expect(response.body).not_to include("Zébu")
    end
  end

  describe "GET /households/switcher" do
    it "lists the households with the role, and the period of a guest, the active one marked" do
      create(:household_member, user:, household: create(:household, name: "Case"))
      create(
        :household_member,
        user:,
        role: :guest,
        household: create(:household, name: "Paul"),
        access_ends_on: Date.new(2027, 1, 4)
      )
      create(
        :household_member,
        user:,
        role: :guest,
        household: create(:household, name: "Gîte"),
        access_starts_on: Date.new(2099, 2, 1)
      )
      create(
        :household_member,
        user:,
        role: :guest,
        household: create(:household, name: "Vieux"),
        access_starts_on: Date.new(2020, 1, 1),
        access_ends_on: Date.new(2020, 2, 1)
      )
      sign_in(user)

      get households_switcher_path, params: { return_to: "/agenda" }

      page = response.parsed_body
      expect(page.text.squish).to include("Case Gestionnaire", "Paul Invité · jusqu'au 4 janvier")
      expect(page.text.squish).to include("Gîte Invité · à partir du 1 février", "Vieux Invité · terminé")
      expect(page.at_css("main [aria-current=true]").text).to include("Case")
      expect(page.at_css("form[action='#{household_selection_path(Household.find_by!(name: 'Paul'))}']")).to be_present
      expect(page.at_css("input[name=return_to][value='/agenda']")).to be_present
      expect(page.at_css("a[href='#{households_path}']")).to be_present
    end
  end

  describe "the household line" do
    it "shows the active household above the banner of a section with several households, not with one" do
      household = create(:household_member, user:, household: create(:household, name: "Case")).household
      sign_in(user)

      get agenda_path
      expect(response.parsed_body.at_css("[aria-label^='Changer de foyer']")).to be_nil

      create(:household_member, user:, household: create(:household, name: "Zébu"))
      get agenda_path

      line = response.parsed_body.at_css("[aria-label='Changer de foyer, foyer actuel : #{household.name}']")
      expect(line).to be_present
      expect(line.ancestors("form").first["action"]).to eq(households_switcher_path)
    end

    it "brings the switch back to the root of the section, or to the wall above its posters" do
      create(:household_member, user:, household: create(:household, name: "Case"))
      create(:household_member, user:, household: create(:household, name: "Zébu"))
      sign_in(user)

      get plants_path
      expect(response.parsed_body.at_css("header input[name=return_to]")["value"]).to eq(plants_path)

      get root_path
      expect(response.parsed_body.at_css("input[name=return_to]")["value"]).to eq(root_path)
    end

    it "is not shown in the sections of research" do
      create(:household_member, user:, household: create(:household, name: "Case"))
      create(:household_member, user:, household: create(:household, name: "Zébu"))
      sign_in(user)

      get recipes_path

      expect(response.parsed_body.at_css("[aria-label^='Changer de foyer']")).to be_nil
    end
  end
end
