require "rails_helper"

# "Depuis un lien" (docs/conception/cuisine.md, § 7): the address of a recipe on another site gives the form of a new
# recipe, filled; nothing is saved. Members only, 20 an hour for each, every failure with its own message. The page is
# the one of a fake fetcher: no network.
RSpec.describe "Recipe imports", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, :with_household, name: "Camille") }
  let(:household) { user.households.sole }
  let(:link) { "https://www.recettes.example.com/rougail" }
  let(:fetcher) { RecipeImport.fetcher }

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def serve_fixture(name, address = link)
    fetcher.serve(address, Rails.root.join("spec/fixtures/recipe_import/#{name}.html").read)
  end

  def import(address = link)
    post recipe_import_path, params: { url: address }
  end

  def alert_text
    response.parsed_body.at_css("[role=alert]")&.text&.squish
  end

  before { Recipes::ImportsController::RATE_LIMIT_STORE.clear }

  it "redirects a visitor to the sign in form" do
    get new_recipe_import_path
    expect(response).to redirect_to(new_session_path)

    post recipe_import_path, params: { url: link }
    expect(response).to redirect_to(new_session_path)
  end

  describe "the address" do
    it "asks for the address of the page" do
      sign_in

      get new_recipe_import_path

      page = response.parsed_body
      expect(page.at_css("h1").text).to include("Depuis un lien")
      expect(page.at_css("form[action='#{recipe_import_path}'] input[type=url][name=url]")).to be_present
      expect(page.text).to include("Rien n'est enregistré avant que tu aies relu la recette.")
    end
  end

  describe "a page that describes its recipe" do
    it "gives the form of a new recipe, filled, and saves nothing" do
      serve_fixture("graph")
      sign_in

      expect { import }.not_to change(Recipe, :count)

      expect(response).to have_http_status(:unprocessable_content)
      page = response.parsed_body
      expect(page.at_css("h1").text).to include("Ajouter une recette")
      expect(page.at_css("form[action='#{recipes_path}'][method=post]")).to be_present
      expect(page.at_css("input[name='recipe[name]']")["value"]).to eq("Rougail saucisses")
      expect(page.at_css("input[type=radio][value=main]")["checked"]).to be_present
      expect(page.at_css("input[name='recipe[prep_minutes]']")["value"]).to eq("15")
      expect(page.at_css("input[name='recipe[cook_minutes]']")["value"]).to eq("65")
      expect(page.at_css("input[name='recipe[servings]']")["value"]).to eq("6")
      expect(page.at_css("textarea[name='recipe[ingredients]']").text.strip)
        .to eq("6 saucisses fumées\n2 tomates\n1 oignon\nsel, poivre")
      expect(page.at_css("textarea[name='recipe[steps]']").text.strip)
        .to eq("Fais dorer les saucisses.\nAjoute les tomates et laisse mijoter 20 min.")
      expect(page.at_css("input[name='recipe[source]']")["value"]).to eq("recettes.example.com")
      expect(page.at_css("input[name='recipe[source_url]']")["value"]).to eq(link)
      expect(page.text).to include("Relis, corrige, puis enregistre")
      expect(page.text).not_to include("raccourci")
      expect(fetcher.requested).to eq([ link ])
    end

    it "can then be saved with the usual form, by the member" do
      serve_fixture("graph")
      sign_in
      import

      post recipes_path, params: { recipe: { name: "Rougail saucisses", servings: "6", source_url: link } }

      expect(response).to redirect_to(recipes_path)
      expect(household.recipes.sole).to have_attributes(name: "Rougail saucisses", created_by: user, source_url: link)
    end

    it "shows what was cut to the limits of a recipe, to be checked" do
      long = Array.new(400) { |index| "ingrédient #{index} #{'x' * 30}" }
      body = { "@type" => "Recipe", "name" => "Longue", "recipeIngredient" => long }.to_json
      fetcher.serve(link, %(<script type="application/ld+json">#{body}</script>))
      sign_in

      import

      expect(response.parsed_body.at_css("[role=status]").text.squish)
        .to include("Trop long pour une recette de l'app, raccourci : ingrédients. Vérifie-les.")
      ingredients = response.parsed_body.at_css("textarea[name='recipe[ingredients]']").text
      expect(ingredients.length).to be <= Recipe::INGREDIENTS_MAX
    end

    it "shows the text of the site as text, never as markup" do
      serve_fixture("malicious")
      sign_in

      import

      page = response.parsed_body
      expect(page.at_css("input[name='recipe[name]']")["value"]).to eq("Gâteau & crème")
      expect(page.css("img, script:not([src]), a[href^='javascript']").select { |node| node.ancestors("form").any? })
        .to be_empty
      expect(response.body).not_to include("onerror", "alert(1)")
    end
  end

  describe "a failure" do
    it "says the site does not describe its recipe" do
      serve_fixture("no_recipe")
      sign_in

      import

      expect(response).to have_http_status(:unprocessable_content)
      expect(alert_text).to eq("Ce site ne décrit pas sa recette. Copie-la à la main.")
      expect(response.parsed_body.at_css("input[type=url]")["value"]).to eq(link)
      expect(Recipe.count).to eq(0)
    end

    {
      invalid_url: "Cette adresse ne peut pas être lue : colle une adresse qui commence par http:// ou https://.",
      refused_address: "Cette adresse n'est pas celle d'un site public : l'app ne peut pas la lire.",
      unreachable: "Impossible de lire ce site pour l'instant. Réessaie plus tard, ou copie la recette à la main.",
      too_large: "Cette page est trop lourde pour être lue. Copie la recette à la main.",
      not_html: "Cette adresse n'est pas une page web. Copie la recette à la main."
    }.each do |code, message|
      it "says why when the page cannot be read (#{code})" do
        fetcher.fail_with(link, code)
        sign_in

        import

        expect(response).to have_http_status(:unprocessable_content)
        expect(alert_text).to eq(message)
        expect(Recipe.count).to eq(0)
      end
    end

    it "says the address cannot be read when none is given" do
      sign_in

      post recipe_import_path, params: { url: "  " }

      expect(response).to have_http_status(:unprocessable_content)
      expect(alert_text).to start_with("Cette adresse ne peut pas être lue")
    end
  end

  describe "rights" do
    it "is for a member, not for a guest" do
      guest = create(:household_member, household:, role: :guest).user
      serve_fixture("graph")
      sign_in(guest)

      get new_recipe_import_path
      expect(response).to have_http_status(:forbidden)

      import
      expect(response).to have_http_status(:forbidden)
      expect(fetcher.requested).to be_empty
    end

    it "is for a member of the household" do
      member = create(:household_member, household:, role: :member).user
      serve_fixture("graph")
      sign_in(member)

      import

      expect(response.parsed_body.at_css("input[name='recipe[name]']")["value"]).to eq("Rougail saucisses")
    end

    it "sends someone without a household to create one" do
      alone = create(:user)
      sign_in(alone)

      get new_recipe_import_path
      expect(response).to redirect_to(new_household_path)

      import
      expect(response).to redirect_to(new_household_path)
      expect(fetcher.requested).to be_empty
    end
  end

  describe "the rate limit" do
    it "answers 429 with its message past 20 a hour, for each member, without reading the page" do
      serve_fixture("graph")
      sign_in

      20.times { import }
      expect(response).to have_http_status(:unprocessable_content)
      import
      expect(response).to have_http_status(:too_many_requests)
      expect(alert_text).to eq("Trop de recettes lues pour l'instant. Réessaie dans une heure, ou copie-la à la main.")
      expect(fetcher.requested.size).to eq(20)

      other = create(:household_member, household:, role: :member).user
      sign_in(other)
      import
      expect(response).to have_http_status(:unprocessable_content)
      expect(fetcher.requested.size).to eq(21)
    end

    it "does not count the display of the address" do
      sign_in

      25.times { get new_recipe_import_path }

      expect(response).to have_http_status(:ok)
    end

    it "starts again an hour later" do
      serve_fixture("graph")
      sign_in
      21.times { import }
      expect(response).to have_http_status(:too_many_requests)

      travel_to(61.minutes.from_now) do
        sign_in
        import
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body.at_css("input[name='recipe[name]']")["value"]).to eq("Rougail saucisses")
      end
    end
  end
end
