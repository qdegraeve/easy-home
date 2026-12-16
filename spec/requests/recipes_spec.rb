require "rails_helper"

# The recipes of the house (ADR 0031, "Cuisine"): the list, the sheet in the modal, the form; members only, never a
# guest nor another household; deleting is for who added a recipe and the managers.
RSpec.describe "Recipes", type: :request do
  let(:user) { create(:user, :with_household, name: "Camille") }
  let(:household) { user.households.sole }

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def member_of_household(role: :member, **attributes)
    create(:household_member, household:, role:, **attributes).user
  end

  it "redirects a visitor to the sign in form" do
    get recipes_path

    expect(response).to redirect_to(new_session_path)
  end

  describe "list" do
    it "shows the recipes by name, without accents nor case, with their time and difficulty" do
      create(:recipe, household:, name: "Tarte aux pommes", prep_minutes: 25, cook_minutes: 30, difficulty: "medium")
      create(:recipe, household:, name: "épinards au curry")
      create(:recipe, household:, name: "Boeuf bourguignon", prep_minutes: 90, difficulty: "hard")
      create(:recipe, name: "Voisin")
      sign_in

      get recipes_path

      cards = response.parsed_body.css("main ul li a")
      expect(cards.map { |card| card.at_css("span.text-xl").text.squish })
        .to eq([ "Boeuf bourguignon", "épinards au curry", "Tarte aux pommes" ])
      expect(cards.map { |card| card.text.squish }).to eq(
        [ "Boeuf bourguignon 1 h 30, difficile", "épinards au curry facile", "Tarte aux pommes 55 min, moyen" ]
      )
      expect(cards.first["data-turbo-frame"]).to eq("modal")
      expect(response.body).not_to include("Voisin")
    end

    it "invites to add the first recipe" do
      sign_in

      get recipes_path

      expect(response.body).to include("Aucune recette pour l&#39;instant", "Ajouter ma première recette")
    end
  end

  describe "sheet" do
    let(:recipe) do
      create(
        :recipe,
        household:,
        created_by: user,
        name: "Rougail saucisses",
        course: "main",
        difficulty: "medium",
        prep_minutes: 15,
        cook_minutes: 40,
        servings: 6,
        vegetarian: false,
        ingredients: "6 saucisses\n\n2 tomates <b>mûres</b>\nsel, poivre",
        steps: "Faire dorer les saucisses.\nLaisse mijoter 20 min.\nServir bien chaud.",
        source: "La recette de mamie",
        source_url: "https://example.com/rougail"
      )
    end

    it "shows the head, then the ingredients, one line each, escaped" do
      sign_in

      get recipe_path(recipe), headers: { "Turbo-Frame" => "modal" }

      page = response.parsed_body
      expect(page.at_css("turbo-frame#modal")).to be_present
      expect(page.at_css("h1").text).to eq("Rougail saucisses")
      expect(page.text.squish).to include("Plat, de Camille", "55 min, moyen")
      expect(page.css("ul li").map { |line| line.text.squish })
        .to eq([ "6 saucisses", "2 tomates <b>mûres</b>", "sel, poivre" ])
      expect(page.at_css("li b")).to be_nil
      expect(page.at_css("a[href='#{edit_recipe_path(recipe)}']")["aria-label"]).to eq("Modifier « Rougail saucisses »")
      tabs = page.css("nav a")
      expect(tabs.map { |tab| tab.text.squish }).to eq([ "Ingrédients", "Étapes", "Notes", "Infos" ])
      expect(tabs.map { |tab| tab["data-turbo-frame"] }.uniq).to eq([ "modal" ])
      expect(tabs.first["aria-current"]).to eq("page")
    end

    it "numbers the steps and shows a timer pill where a duration is written" do
      sign_in

      get recipe_path(recipe, tab: "steps")

      steps = response.parsed_body.css("ol li")
      expect(steps.map { |step| step.text.squish }).to eq(
        [ "1 Faire dorer les saucisses.", "2 Laisse mijoter 20 min. Minuteur : 20 min", "3 Servir bien chaud." ]
      )
    end

    it "gives the facts and opens the source link in a new tab" do
      sign_in

      get recipe_path(recipe, tab: "infos")

      page = response.parsed_body
      expect(page.css("dl > div").map { |fact| fact.text.squish }).to eq(
        [
          "Type Plat", "Difficulté Moyen", "Préparation (minutes) 15 min", "Cuisson (minutes) 40 min",
          "Pour combien de personnes 6 personnes", "Végétarien Non", "Source La recette de mamie"
        ]
      )
      link = page.at_css("a[href='https://example.com/rougail']")
      expect([ link["target"], link["rel"] ]).to eq([ "_blank", "noopener noreferrer" ])
    end

    it "shows what is good to know in the Infos, as text with its line breaks, and nothing when there is none" do
      recipe.update!(good_to_know: "Conservation : 3 jours\n<b>Astuce</b> : plus mûres")
      sign_in

      get recipe_path(recipe, tab: "infos")

      section = response.parsed_body.at_css("section[aria-labelledby=recipe-good-to-know-title]")
      expect(section.at_css("h2").text).to eq("À savoir")
      expect(section.at_css("p").text).to eq("Conservation : 3 jours\n<b>Astuce</b> : plus mûres")
      expect(section.at_css("p")["class"]).to include("whitespace-pre-line")
      expect(section.at_css("b")).to be_nil

      recipe.update!(good_to_know: nil)
      get recipe_path(recipe, tab: "infos")
      expect(response.parsed_body.at_css("#recipe-good-to-know-title")).to be_nil
    end

    it "says none for a time of zero, names no author without account, and offers no link without source" do
      lonely = create(:recipe, household:, name: "Salade", created_by: nil)
      sign_in

      get recipe_path(lonely, tab: "infos")

      page = response.parsed_body
      expect(page.text.squish).to include("Préparation (minutes) Aucune", "Cuisson (minutes) Aucune")
      expect(page.css("main a[target=_blank]")).to be_empty
      get recipe_path(lonely)
      expect(response.parsed_body.text.squish).to include("Plat facile", "Aucun ingrédient pour l'instant.")
      expect(response.parsed_body.text).not_to include(", de ")
    end

    it "falls back on the ingredients for an unknown tab" do
      sign_in

      get recipe_path(recipe, tab: "bogus")

      expect(response.parsed_body.at_css("nav a[aria-current=page]").text.squish).to eq("Ingrédients")
    end

    it "is a page of its own when visited directly" do
      sign_in

      get recipe_path(recipe)

      expect(response.parsed_body.css("turbo-frame#modal").map { |frame| frame.text.squish }).to eq([ "" ])
      expect(response.parsed_body.at_css("h1").text).to include("Rougail saucisses")
    end
  end

  describe "form" do
    it "offers the course and the difficulty in pills, Plat and Facile checked" do
      sign_in

      get new_recipe_path

      page = response.parsed_body
      expect(page.css("form label").map { |label| label.text.squish }).to include(
        "Nom", "Ingrédients", "Étapes", "À savoir", "Entrée", "Plat", "Dessert", "Goûter", "Apéro", "Facile", "Moyen",
        "Difficile", "Préparation", "Cuisson", "Pour", "Végétarien", "Source", "Lien de la source"
      )
      expect(page.at_css("form[action='#{recipes_path}']").css("label").map { |label| label.text.squish }.first(4))
        .to eq([ "Nom", "Ingrédients", "Étapes", "À savoir" ])
      expect(page.at_css("input[type=radio][value=main]")["checked"]).to be_present
      expect(page.at_css("input[type=radio][value=easy]")["checked"]).to be_present
      expect(page.at_css("input[name='recipe[servings]']")["value"]).to eq("4")
      expect(page.at_css("input[name='recipe[source_url]']")["type"]).to eq("url")
      expect(page.text).to include("Un par ligne, avec sa quantité", "Une durée (« 20 min ») devient un minuteur.")
    end

    it "offers the text to transcribe on the left and the form of the recipe on the right" do
      sign_in

      get new_recipe_path

      page = response.parsed_body
      expect(page.at_css("h1").text).to include("Nouvelle recette")
      transcription = page.at_css("form[action='#{recipe_transcription_path}'][method=post]")
      expect(transcription.at_css("textarea[name=text]")).to be_present
      expect(transcription.at_css("input[type=submit]")["value"]).to eq("Transcrire")
      expect(page.css("[role=tab]").map { |tab| tab.text.squish }).to eq([ "Texte d'origine", "Recette" ])
      expect(page.at_css("form[action='#{recipes_path}'] input[name='recipe[name]']")).to be_present
      expect(page.text).to include("Rien n'est enregistré")
      expect(page.at_css("[data-recipe-composer-target=draft]")["data-transcribed"]).to eq("false")
    end

    it "no longer has a page to choose how to start, nor one for a link" do
      sign_in

      get new_recipe_path(write: 1)

      expect(response.parsed_body.at_css("form[action='#{recipe_transcription_path}']")).to be_present
      expect { Rails.application.routes.recognize_path("/recettes/import/new") }
        .to raise_error(ActionController::RoutingError)
    end

    it "offers to add a recipe from the +" do
      sign_in

      get new_house_item_path

      expect(response.parsed_body.at_css("a[href='#{new_recipe_path}']").text.squish).to include("Une recette")
    end

    it "offers deleting to who added the recipe and to a manager, not to another member" do
      recipe = create(:recipe, household:, name: "Tarte", created_by: user)
      other_member = member_of_household
      sign_in(other_member)

      get edit_recipe_path(recipe)
      expect(response.body).to include("Enregistrer")
      expect(response.body).not_to include("Supprimer la recette")

      sign_in(user)
      get edit_recipe_path(recipe)
      expect(response.body).to include("Supprimer la recette", "Les avis du foyer disparaissent aussi.")
    end
  end

  describe "adding, changing and deleting" do
    it "does all three for the member who added the recipe" do
      sign_in

      post recipes_path, params: {
        recipe: {
          name: " Rougail ", course: "dessert", difficulty: "hard", prep_minutes: "10", cook_minutes: "20",
          servings: "6", vegetarian: "1", ingredients: "2 tomates", steps: "Cuire 5 min",
          good_to_know: " Se garde 3 jours ", source: "Mamie",
          source_url: "https://example.com/r"
        }
      }

      added = household.recipes.sole
      expect(response).to redirect_to(recipes_path)
      expect(flash[:notice]).to eq("Recette « Rougail » ajoutée.")
      expect(added).to have_attributes(
        name: "Rougail", course: "dessert", difficulty: "hard", prep_minutes: 10, cook_minutes: 20, servings: 6,
        vegetarian: true, created_by: user, good_to_know: "Se garde 3 jours"
      )

      patch recipe_path(added), params: { recipe: { name: "Rougail saucisses", servings: "8" } }
      expect(response).to redirect_to(recipes_path)
      expect(flash[:notice]).to eq("Recette « Rougail saucisses » enregistrée.")
      expect(added.reload).to have_attributes(name: "Rougail saucisses", servings: 8, created_by: user)

      delete recipe_path(added)
      expect(response).to redirect_to(recipes_path)
      expect(flash[:notice]).to eq("Recette « Rougail saucisses » supprimée.")
      expect(household.recipes).to be_empty
    end

    it "lets another member change a recipe but not delete it, and a manager delete it" do
      recipe = create(:recipe, household:, name: "Tarte", created_by: user)
      other_member = member_of_household
      sign_in(other_member)

      patch recipe_path(recipe), params: { recipe: { name: "Tarte fine" } }
      expect(recipe.reload.name).to eq("Tarte fine")
      expect(recipe.created_by).to eq(user)

      delete recipe_path(recipe)
      expect(response).to have_http_status(:forbidden)
      expect(household.recipes.count).to eq(1)

      sign_in(member_of_household(role: :manager))
      delete recipe_path(recipe)
      expect(response).to redirect_to(recipes_path)
      expect(household.recipes).to be_empty
    end

    it "refuses a javascript link, showing the error and keeping what was typed" do
      sign_in

      post recipes_path, params: { recipe: { name: "Piège", source_url: "javascript:alert(1)" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.at_css("ul[role=alert]").text).to include("doit commencer par http:// ou https://")
      expect(response.parsed_body.at_css("input[name='recipe[name]']")["value"]).to eq("Piège")
      # On a phone, the tab with the errors is the one shown.
      expect(response.parsed_body.at_css("#recipe-tab-recipe")["aria-selected"]).to eq("true")
      expect(response.parsed_body.at_css("#recipe-panel-text")["class"]).to include("max-md:hidden")
      expect(Recipe.count).to eq(0)

      recipe = create(:recipe, household:)
      patch recipe_path(recipe), params: { recipe: { source_url: "javascript:alert(1)" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(recipe.reload.source_url).to be_nil
    end

    it "re-renders the form for a missing name, an unknown course and too many servings" do
      sign_in

      post recipes_path, params: { recipe: { name: "" } }
      expect(response).to have_http_status(:unprocessable_content)
      post recipes_path, params: { recipe: { name: "Tarte", course: "brunch" } }
      expect(response).to have_http_status(:unprocessable_content)
      post recipes_path, params: { recipe: { name: "Tarte", servings: "80" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(Recipe.count).to eq(0)
    end

    it "saves a cleared time as zero" do
      recipe = create(:recipe, household:, prep_minutes: 15, cook_minutes: 40)
      sign_in

      patch recipe_path(recipe), params: { recipe: { prep_minutes: "", cook_minutes: "" } }

      expect(response).to redirect_to(recipes_path)
      expect(recipe.reload).to have_attributes(prep_minutes: 0, cook_minutes: 0)
    end

    it "does not let the author be set from the form" do
      sign_in

      post recipes_path, params: { recipe: { name: "Tarte", created_by_id: create(:user).id } }

      expect(household.recipes.sole.created_by).to eq(user)
    end
  end

  describe "rights" do
    it "keeps another household's recipes out of reach" do
      secret = create(:recipe, name: "Voisin")
      sign_in

      get recipe_path(secret)
      expect(response).to have_http_status(:not_found)
      get edit_recipe_path(secret)
      expect(response).to have_http_status(:not_found)
      patch recipe_path(secret), params: { recipe: { name: "Mien" } }
      expect(response).to have_http_status(:not_found)
      delete recipe_path(secret)
      expect(response).to have_http_status(:not_found)
      expect(secret.reload.name).to eq("Voisin")
    end

    it "refuses a guest, even given everything, and hides the section from them" do
      tarte = create(:recipe, household:, name: "Tarte")
      sign_in(member_of_household(role: :guest, guest_full_access: true))

      get recipes_path
      expect(response).to have_http_status(:forbidden)
      get recipe_path(tarte)
      expect(response).to have_http_status(:not_found)
      post recipes_path, params: { recipe: { name: "Intrus" } }
      expect(response).to have_http_status(:forbidden)
      delete recipe_path(tarte)
      expect(response).to have_http_status(:not_found)
      expect(household.recipes.pluck(:name)).to eq([ "Tarte" ])

      get root_path
      expect(response.parsed_body.at_css("a[href='#{recipes_path}']")).to be_nil
    end

    it "refuses a read-only guest" do
      sign_in(member_of_household(role: :guest, guest_read_only: true))

      get recipes_path

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "the wall" do
    it "shows the poster with the number of recipes" do
      sign_in

      get root_path
      expect(response.parsed_body.at_css("[data-section=kitchen]").text.squish).to eq("Cuisine Aucune recette")

      create(:recipe, household:)
      get root_path
      expect(response.parsed_body.at_css("[data-section=kitchen]").text.squish).to eq("Cuisine 1 recette")

      create(:recipe, household:)
      create(:recipe)
      get root_path
      expect(response.parsed_body.at_css("[data-section=kitchen]").text.squish).to eq("Cuisine 2 recettes")
      expect(response.parsed_body.at_css("[data-section=kitchen]")["data-ink"]).to eq("coral")
      expect(response.parsed_body.at_css("[data-section=kitchen] a")["href"])
        .to eq(recipes_path)
    end
  end
end
