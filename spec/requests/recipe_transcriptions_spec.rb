require "rails_helper"

# "Transcrire" of a new recipe (docs/conception/cuisine.md, § 7): the text on the left, pasted or the address of a
# recipe on another site, gives the right part of the page, filled, as a Turbo Stream; nothing is saved. Members only,
# 30 an hour for each, every failure with its own message. A page is the one of a fake fetcher: no network.
RSpec.describe "Recipe transcriptions", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, :with_household, name: "Camille") }
  let(:household) { user.households.sole }
  let(:link) { "https://www.recettes.example.com/rougail" }
  let(:fetcher) { RecipeImport.fetcher }
  let(:pasted) do
    <<~TEXT
      Gratin de chouchou pour 5

      Ingrédients (plat de 25 cm)
      3 chouchous
      200 g de gruyère
      1 sachet de levure et 1 c. à café de cannelle

      Étapes
      Coupe les chouchous en fines rondelles.
      Enfourne 30 min à 200 °C.

      Astuce : encore meilleur le lendemain.
    TEXT
  end

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def serve_fixture(name, address = link)
    fetcher.serve(address, Rails.root.join("spec/fixtures/recipe_import/#{name}.html").read)
  end

  def transcribe(text = pasted)
    post recipe_transcription_path, params: { text: }, as: :turbo_stream
  end

  def stream
    Nokogiri::HTML5.fragment(response.body)
  end

  def draft
    stream.at_css("turbo-stream[action=replace][target=recipe-draft]")
  end

  def error_text
    stream.at_css("turbo-stream[action=update][target=recipe-transcription-error]").text.squish
  end

  before { Recipes::TranscriptionsController::RATE_LIMIT_STORE.clear }

  it "redirects a visitor to the sign in form" do
    post recipe_transcription_path, params: { text: pasted }

    expect(response).to redirect_to(new_session_path)
  end

  describe "a pasted text" do
    it "replaces the right part with the form of a new recipe, filled, and saves nothing" do
      sign_in

      expect { transcribe }.not_to change(Recipe, :count)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(draft.at_css("input[name='recipe[name]']")["value"]).to eq("Gratin de chouchou")
      expect(draft.at_css("input[name='recipe[servings]']")["value"]).to eq("5")
      expect(draft.at_css("textarea[name='recipe[ingredients]']").text.strip)
        .to eq("3 chouchous\n200 g de gruyère\n1 sachet de levure et 1 c. à café de cannelle")
      expect(draft.at_css("textarea[name='recipe[steps]']").text.strip)
        .to eq("Coupe les chouchous en fines rondelles.\nEnfourne 30 min à 200 °C.")
      expect(draft.at_css("textarea[name='recipe[good_to_know]']").text.strip)
        .to eq("Plat de 25 cm\n\nAstuce : encore meilleur le lendemain.")
      expect(draft.at_css("form[action='#{recipes_path}'][method=post]")).to be_present
      expect(draft.at_css("#recipe-draft")["data-transcribed"]).to eq("true")
      expect(fetcher.requested).to be_empty
    end

    it "says what was found, and the line with two ingredients" do
      sign_in

      transcribe

      expect(draft.at_css("[role=status]").text.squish)
        .to eq("Transcrite : 3 ingrédients, 2 étapes, 2 infos dans À savoir. Vérifie, puis ajoute la recette.")
      expect(draft.text.squish).to include(
        "Une ligne semble contenir deux ingrédients : « 1 sachet de levure et 1 c. à café de cannelle ». " \
        "Coupe-la pour bien les envoyer aux courses."
      )
      expect(draft.text).not_to include("Le texte ne donne pas de nom")
    end

    it "quotes every line with two ingredients" do
      sign_in

      transcribe("3 chouchous\n1 sachet de levure et 1 c. à café de cannelle\n1 pincée de sel et 1 pincée de muscade")

      expect(draft.text.squish).to include(
        "2 lignes semblent contenir deux ingrédients : « 1 sachet de levure et 1 c. à café de cannelle », " \
        "« 1 pincée de sel et 1 pincée de muscade ». Coupe-les pour bien les envoyer aux courses."
      )
    end

    it "says when the text gives no name, and flags the field" do
      sign_in

      transcribe("3 chouchous\n200 g de gruyère")

      expect(draft.at_css("input[name='recipe[name]']")["aria-invalid"]).to eq("true")
      expect(draft.text.squish).to include("Le texte ne donne pas de nom : écris-le.")
    end

    it "says what was cut to the limits of a recipe, to be checked" do
      sign_in

      transcribe("Longue\n\nIngrédients\n#{(1..700).map { |number| "#{number} oignons rouges" }.join("\n")}")

      expect(draft.at_css("[role=status]").text.squish)
        .to include("Trop long pour une recette de l'app, raccourci : ingrédients. Vérifie-les.")
      expect(draft.at_css("textarea[name='recipe[ingredients]']").text.length).to be <= Recipe::INGREDIENTS_MAX
    end

    it "shows the text as text, never as markup" do
      sign_in

      transcribe("<img src=x onerror=alert(1)>\n3 oignons <script>alert(2)</script>")

      expect(response.body).not_to include("<img", "<script")
      expect(draft.css("img, script")).to be_empty
    end

    it "can then be saved with the usual form, by the member" do
      sign_in
      transcribe

      post recipes_path, params: { recipe: { name: "Gratin de chouchou", servings: "5", good_to_know: "Astuce" } }

      expect(response).to redirect_to(recipes_path)
      expect(household.recipes.sole).to have_attributes(created_by: user, good_to_know: "Astuce")
    end

    it "asks for a text when none is given" do
      sign_in

      transcribe("  \n ")

      expect(response).to have_http_status(:unprocessable_content)
      expect(error_text).to eq("Colle d'abord un texte ou un lien.")
      expect(stream.at_css("turbo-stream[target=recipe-draft]")).to be_nil
    end
  end

  describe "an address" do
    it "reads the page and fills the form with it, the source included, saving nothing" do
      serve_fixture("graph")
      sign_in

      expect { transcribe(link) }.not_to change(Recipe, :count)

      expect(response).to have_http_status(:ok)
      expect(draft.at_css("input[name='recipe[name]']")["value"]).to eq("Rougail saucisses")
      expect(draft.at_css("input[type=radio][value=main]")["checked"]).to be_present
      expect(draft.at_css("input[name='recipe[prep_minutes]']")["value"]).to eq("15")
      expect(draft.at_css("input[name='recipe[cook_minutes]']")["value"]).to eq("65")
      expect(draft.at_css("input[name='recipe[servings]']")["value"]).to eq("6")
      expect(draft.at_css("textarea[name='recipe[ingredients]']").text.strip)
        .to eq("6 saucisses fumées\n2 tomates\n1 oignon\nsel, poivre")
      expect(draft.at_css("input[name='recipe[source]']")["value"]).to eq("recettes.example.com")
      expect(draft.at_css("input[name='recipe[source_url]']")["value"]).to eq(link)
      expect(draft.at_css("[role=status]").text.squish)
        .to eq("Lue sur le site : 4 ingrédients, 2 étapes. Vérifie, puis ajoute la recette.")
      expect(fetcher.requested).to eq([ link ])
    end

    it "reads an address that has a text around it as a text" do
      sign_in

      transcribe("Voir #{link}")

      expect(fetcher.requested).to be_empty
    end

    it "shows what was cut to the limits of a recipe, to be checked" do
      long = Array.new(400) { |index| "ingrédient #{index} #{'x' * 30}" }
      body = { "@type" => "Recipe", "name" => "Longue", "recipeIngredient" => long }.to_json
      fetcher.serve(link, %(<script type="application/ld+json">#{body}</script>))
      sign_in

      transcribe(link)

      expect(draft.at_css("[role=status]").text.squish)
        .to include("Trop long pour une recette de l'app, raccourci : ingrédients. Vérifie-les.")
    end

    it "shows the text of the site as text, never as markup" do
      serve_fixture("malicious")
      sign_in

      transcribe(link)

      expect(draft.at_css("input[name='recipe[name]']")["value"]).to eq("Gâteau & crème")
      expect(draft.css("img, script:not([src]), a[href^='javascript']")).to be_empty
      expect(response.body).not_to include("onerror", "alert(1)")
    end

    it "says the site does not describe its recipe, and keeps the right part" do
      serve_fixture("no_recipe")
      sign_in

      transcribe(link)

      expect(response).to have_http_status(:unprocessable_content)
      expect(error_text).to eq("Ce site ne décrit pas sa recette. Copie-la à la main.")
      expect(stream.at_css("turbo-stream[target=recipe-draft]")).to be_nil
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

        transcribe(link)

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_text).to eq(message)
        expect(Recipe.count).to eq(0)
      end
    end
  end

  describe "rights" do
    it "is for a member, not for a guest" do
      guest = create(:household_member, household:, role: :guest).user
      serve_fixture("graph")
      sign_in(guest)

      transcribe
      expect(response).to have_http_status(:forbidden)

      transcribe(link)
      expect(response).to have_http_status(:forbidden)
      expect(fetcher.requested).to be_empty
    end

    it "is for a member of the household" do
      member = create(:household_member, household:, role: :member).user
      sign_in(member)

      transcribe

      expect(draft.at_css("input[name='recipe[name]']")["value"]).to eq("Gratin de chouchou")
    end

    it "sends someone without a household to create one" do
      alone = create(:user)
      sign_in(alone)

      transcribe
      expect(response).to redirect_to(new_household_path)

      transcribe(link)
      expect(response).to redirect_to(new_household_path)
      expect(fetcher.requested).to be_empty
    end
  end

  describe "the rate limit" do
    it "answers 429 with its message past 30 a hour, for each member, without reading the page" do
      serve_fixture("graph")
      sign_in

      30.times { transcribe(link) }
      expect(response).to have_http_status(:ok)
      transcribe(link)
      expect(response).to have_http_status(:too_many_requests)
      expect(error_text)
        .to eq("Trop de transcriptions pour l'instant. Réessaie dans une heure, ou écris la recette à la main.")
      expect(fetcher.requested.size).to eq(30)

      other = create(:household_member, household:, role: :member).user
      sign_in(other)
      transcribe(link)
      expect(response).to have_http_status(:ok)
      expect(fetcher.requested.size).to eq(31)
    end

    it "also limits the texts" do
      sign_in

      31.times { transcribe }

      expect(response).to have_http_status(:too_many_requests)
    end

    it "does not count the display of the page" do
      sign_in

      35.times { get new_recipe_path }

      expect(response).to have_http_status(:ok)
    end

    it "starts again an hour later" do
      sign_in
      31.times { transcribe }
      expect(response).to have_http_status(:too_many_requests)

      travel_to(61.minutes.from_now) do
        sign_in
        transcribe
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
