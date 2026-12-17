require "rails_helper"

# The cooking mode of a recipe (ADR 0031, docs/conception/cuisine.md, § 6): a full-screen page for the chosen number of
# people; "Terminé" notes the recipe cooked today, once a day for each member. Members only.
RSpec.describe "Recipe cooking mode", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, :with_household, name: "Camille") }
  let(:household) { user.households.sole }
  let(:recipe) do
    create(
      :recipe,
      household:,
      name: "Rougail saucisses",
      servings: 4,
      ingredients: "400 g de riz\n2 tomates\nsel, poivre",
      steps: "Faire dorer les saucisses.\nLaisse mijoter 20 min.\nServir bien chaud."
    )
  end

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def member_of_household(role: :member, **attributes)
    create(:household_member, household:, role:, **attributes).user
  end

  describe "GET /recettes/:id/cuisiner" do
    it "shows every step, the first one alone, with its timer and what comes next, without rail" do
      sign_in

      get recipe_cooking_mode_path(recipe)

      page = response.parsed_body
      steps = page.css("[data-cooking-target=step]")
      expect(response).to have_http_status(:ok)
      expect(steps.map { |step| step.at_css("p").text.squish }).to eq(
        [ "Faire dorer les saucisses.", "Laisse mijoter 20 min.", "Servir bien chaud." ]
      )
      expect(steps.map { |step| step.key?("hidden") }).to eq([ false, true, true ])
      expect(steps.first.text).to include("Ensuite : Laisse mijoter 20 min.")
      expect(steps[1].at_css("button[data-minutes='20']").text.squish).to eq("Lancer le minuteur : 20 min")
      expect(steps[2].text).not_to include("Ensuite")
      expect(steps.map { |step| step.at_css("h2").text }).to eq(
        [ "Étape 1 sur 3", "Étape 2 sur 3", "Étape 3 sur 3" ]
      )
      expect(page.at_css("header").text).not_to include("Étape")
      expect(page.at_css("[data-cooking-target=finish]")["hidden"]).to be_present
      expect(page.at_css("nav[data-rail]")).to be_nil
    end

    it "lists the ingredients for the chosen number of people" do
      sign_in

      get recipe_cooking_mode_path(recipe, servings: 8)

      ingredients = response.parsed_body.css("aside li").map { |item| item.text.squish }
      expect(ingredients).to eq([ "800 g de riz", "4 tomates", "sel, poivre" ])
      expect(response.parsed_body.at_css("aside h2").text.squish).to eq("Ingrédients pour 8 personnes")
    end

    it "offers Terminé at once for a recipe of a single step" do
      single = create(:recipe, household:, steps: "Tout mélanger.")
      sign_in

      get recipe_cooking_mode_path(single)

      expect(response.parsed_body.at_css("[data-cooking-target=finish]")).not_to have_attribute("hidden")
      expect(response.parsed_body.at_css("[data-cooking-target=next]")).to have_attribute("hidden")
    end

    it "sends back to the sheet a recipe without steps" do
      empty = create(:recipe, household:, steps: nil)
      sign_in

      get recipe_cooking_mode_path(empty, servings: 6)

      expect(response).to redirect_to(recipe_path(empty, tab: "steps", servings: 6))
      expect(flash[:alert]).to include("pas encore d'étapes")
    end

    it "offers Plein écran in a browser, not in the Android app" do
      sign_in

      get recipe_cooking_mode_path(recipe)
      expect(response.parsed_body.at_css("button[data-controller=fullscreen]").text).to eq("Plein écran")

      get recipe_cooking_mode_path(recipe), headers: { "User-Agent" => "Hotwire Native Android" }
      expect(response.parsed_body.at_css("button[data-controller=fullscreen]")).to be_nil
    end

    it "is linked from the sheet with the chosen number of people" do
      sign_in

      get recipe_path(recipe, servings: 6)

      expect(response.parsed_body.at_css("a[href='#{recipe_cooking_mode_path(recipe, servings: 6)}']").text)
        .to eq("Cuisiner")
    end
  end

  describe "POST /recettes/:id/cuisiner" do
    it "notes the recipe cooked today for the member and goes back to the list with a message" do
      travel_to(Time.zone.local(2026, 12, 15, 12)) do
        sign_in

        post recipe_cooking_mode_path(recipe)

        expect(response).to redirect_to(recipes_path)
        expect(flash[:notice]).to eq("Bravo ! « Rougail saucisses » est notée : faite aujourd'hui.")
        expect(recipe.cookings.pluck(:cooked_by_id, :cooked_on)).to eq([ [ user.id, Date.new(2026, 12, 15) ] ])
      end
    end

    it "leaves the cooking screen in the Android app, the list keeping the message" do
      sign_in

      post recipe_cooking_mode_path(recipe), headers: { "User-Agent" => "Hotwire Native Android" }

      expect(response).to redirect_to("/recede_historical_location")
      expect(flash[:notice]).to include("Rougail saucisses")
      expect(recipe.cookings.count).to eq(1)
    end

    it "notes it once a day for a member, but once each for two members" do
      travel_to(Time.zone.local(2026, 12, 15, 12)) do
        sign_in
        2.times { post recipe_cooking_mode_path(recipe) }
        expect(recipe.cookings.count).to eq(1)

        delete session_path
        sign_in(member_of_household)
        post recipe_cooking_mode_path(recipe)

        expect(recipe.cookings.count).to eq(2)
      end
    end

    it "keeps another household's recipes out of reach" do
      secret = create(:recipe, name: "Voisin", steps: "Une étape.")
      sign_in

      get recipe_cooking_mode_path(secret)
      expect(response).to have_http_status(:not_found)
      post recipe_cooking_mode_path(secret)
      expect(response).to have_http_status(:not_found)
      expect(secret.cookings).to be_empty
    end

    it "refuses a guest, who sees no recipe" do
      sign_in(member_of_household(role: :guest, guest_full_access: true))

      get recipe_cooking_mode_path(recipe)
      expect(response).to have_http_status(:not_found)
      post recipe_cooking_mode_path(recipe)
      expect(response).to have_http_status(:not_found)
      expect(recipe.cookings).to be_empty
    end

    it "redirects a visitor to the sign in form" do
      post recipe_cooking_mode_path(recipe)

      expect(response).to redirect_to(new_session_path)
    end
  end
end
