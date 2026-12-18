require "rails_helper"

# The kitchen of the community (ADR 0033, docs/conception/plusieurs-foyers.md, § 4): the recipes of every household of
# the account in one list, the household of a new recipe, the shopping list of the active household. A guest sees no
# recipe here without the kitchen opened to them (spec/requests/recipe_guests_spec.rb).
RSpec.describe "Recipes of the community", type: :request do
  let(:user) { create(:user, name: "Camille") }
  let!(:case_household) { create(:household_member, user:, household: create(:household, name: "La Case")).household }
  let!(:gite) { create(:household_member, user:, household: create(:household, name: "Le Gîte")).household }
  let!(:paul) do
    create(:household_member, user:, household: create(:household, name: "Maison de Paul"), role: :guest).household
  end
  let(:stranger) { create(:household, name: "Étranger") }
  let(:valid_recipe) { { recipe: { name: "Bouchons vapeur", course: "main", difficulty: "easy" } } }

  before { post session_path, params: { email: user.email, password: "passwordpassword" } }

  def select_household(household)
    post household_selection_path(household)
  end

  def card_for(recipe)
    response.parsed_body.at_css("li:has(a##{ActionView::RecordIdentifier.dom_id(recipe)})")
  end

  def active_household_name
    get today_path
    response.parsed_body.at_css("button[aria-haspopup=dialog]")["aria-label"]
  end

  describe "the list" do
    let!(:rougail) { create(:recipe, household: case_household, name: "Rougail saucisses") }
    let!(:salade) { create(:recipe, household: gite, name: "Salade de palmiste") }

    before { create(:recipe, household: paul, name: "Cari de Paul") }

    it "lists the recipes of every household where the account is a member, each with its household" do
      get recipes_path

      expect(response.body).not_to include("Cari de Paul", "Étranger")
      expect(card_for(rougail).at_css("a").text.squish).to include("Rougail saucisses", "La Case")
      expect(card_for(salade).at_css("a").text.squish).to include("Salade de palmiste", "Le Gîte")
      expect(card_for(rougail)["data-household"]).to eq(case_household.id.to_s)
      expect(card_for(salade)["data-household"]).to eq(gite.id.to_s)
    end

    it "makes the tag of the active household light and the others dark" do
      get recipes_path

      expect(card_for(rougail).at_css("span.bg-sheet").text).to eq("La Case")
      expect(card_for(rougail).at_css("span.bg-ink")).to be_nil
      expect(card_for(salade).at_css("span.bg-ink").text).to eq("Le Gîte")

      select_household(gite)
      get recipes_path

      expect(card_for(rougail).at_css("span.bg-ink").text).to eq("La Case")
      expect(card_for(salade).at_css("span.bg-sheet").text).to eq("Le Gîte")
    end

    it "offers the household filter under the filters, the kitchens by name after 'Tous les foyers'" do
      get recipes_path

      select = response.parsed_body.at_css("select[data-recipe-list-target=household]")
      expect(select.css("option").map { |option| [ option.text, option["value"] ] }).to eq(
        [ [ "Tous les foyers", "" ], [ "La Case", case_household.id.to_s ], [ "Le Gîte", gite.id.to_s ] ]
      )
    end

    it "shows the section whatever the active household, even a household where the account is a guest" do
      select_household(paul)

      get recipes_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Rougail saucisses", "Salade de palmiste")
      expect(response.body).not_to include("Cari de Paul")
      get root_path
      expect(response.parsed_body.css("a").map { |link| link["href"] }).to include(recipes_path)
    end

    it "suggests the idea of the evening among the community, the active household first" do
      [ rougail, salade ].each do |recipe|
        create(:recipe_cooking, recipe:, cooked_on: (recipe == rougail ? 10 : 40).days.ago.to_date)
        create(:recipe_rating, recipe:, value: 1)
      end

      get recipes_path
      expect(response.parsed_body.at_css("#recipe-idea + div p").text).to eq("Rougail saucisses")

      select_household(gite)
      get recipes_path
      expect(response.parsed_body.at_css("#recipe-idea + div p").text).to eq("Salade de palmiste")
    end

    it "falls back on the other households when the active one has no idea" do
      create(:recipe_cooking, recipe: salade, cooked_on: 40.days.ago.to_date)
      create(:recipe_rating, recipe: salade, value: 1)

      get recipes_path

      expect(response.parsed_body.at_css("#recipe-idea + div p").text).to eq("Salade de palmiste")
    end
  end

  describe "the wall" do
    it "counts the recipes of the community on the Cuisine poster, even from a guest household" do
      create(:recipe, household: case_household)
      create(:recipe, household: gite)
      create(:recipe, household: paul)
      select_household(paul)

      get root_path

      expect(response.parsed_body.at_css("[data-section=kitchen]").text).to include("2 recettes")
    end
  end

  describe "the list of an account with a single kitchen" do
    let(:solo) { create(:user, :with_household) }

    it "has neither tag nor household filter" do
      recipe = create(:recipe, household: solo.households.sole, name: "Tarte aux pommes")
      delete session_path
      post session_path, params: { email: solo.email, password: "passwordpassword" }

      get recipes_path

      expect(card_for(recipe).at_css("span.border-ink")).to be_nil
      expect(card_for(recipe)["data-household"]).to be_present
      expect(response.parsed_body.at_css("select[data-recipe-list-target=household]")).to be_nil
      expect(response.body).not_to include("Tous les foyers")
    end

    it "is still a kitchen when the other household is one where the account is a guest" do
      lonely = create(:user)
      create(:household_member, user: lonely, household: create(:household, name: "A"))
      create(:household_member, user: lonely, household: create(:household, name: "B"), role: :guest)
      delete session_path
      post session_path, params: { email: lonely.email, password: "passwordpassword" }

      get recipes_path

      expect(response.parsed_body.at_css("select[data-recipe-list-target=household]")).to be_nil
    end
  end

  describe "the sheet of a recipe of another household" do
    let(:recipe) { create(:recipe, household: gite, name: "Salade de palmiste", ingredients: "2 palmistes") }

    it "says its household under the title and keeps the rights of that household" do
      get recipe_path(recipe)

      expect(response.parsed_body.at_css("span.bg-ink").text).to eq("Le Gîte")
      expect(response.parsed_body.at_css("a[href='#{edit_recipe_path(recipe)}']")).to be_present
    end

    it "hides the pencil from who may not change the recipe" do
      allow_any_instance_of(RecipePolicy).to receive(:edit?).and_return(false)

      get recipe_path(recipe)

      expect(response.parsed_body.at_css("a[href='#{edit_recipe_path(recipe)}']")).to be_nil
    end

    it "does not make its household the active one" do
      get recipe_path(recipe)
      expect(response).to have_http_status(:ok)

      expect(active_household_name).to include("La Case")
    end

    it "says nothing of the household for a single kitchen" do
      solo = create(:user, :with_household)
      own = create(:recipe, household: solo.households.sole)
      delete session_path
      post session_path, params: { email: solo.email, password: "passwordpassword" }

      get recipe_path(own)

      expect(response.parsed_body.at_css("span.border-ink")).to be_nil
    end

    it "stays a 404 for a household out of the account's scope" do
      get recipe_path(create(:recipe, household: stranger))

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "a new recipe" do
    def select_options
      response.parsed_body.at_css("select[name=household_id]")&.css("option")&.map { |option| option.text }
    end

    it "goes to the active household by default, which the account may choose among the households it can add to" do
      select_household(gite)

      get new_recipe_path

      expect(select_options).to eq([ "La Case", "Le Gîte" ])
      expect(response.parsed_body.at_css("select[name=household_id] option[selected]").text).to eq("Le Gîte")
      expect(response.parsed_body.at_css("select[name=household_id]")["form"]).to eq("recipe-form")
    end

    it "goes to the first household by name where the account may add one, when the active one is a guest one" do
      select_household(paul)

      get new_recipe_path

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.at_css("select[name=household_id] option[selected]").text).to eq("La Case")
      expect(select_options).not_to include("Maison de Paul")
    end

    it "has no household field without a choice" do
      solo = create(:user, :with_household)
      delete session_path
      post session_path, params: { email: solo.email, password: "passwordpassword" }

      get new_recipe_path

      expect(response.parsed_body.at_css("select[name=household_id]")).to be_nil
    end

    it "creates the recipe in the household chosen" do
      expect { post recipes_path, params: valid_recipe.merge(household_id: gite.id) }
        .to change { gite.recipes.count }.by(1)

      expect(Recipe.last.created_by).to eq(user)
    end

    it "creates it in the active household without any choice" do
      select_household(gite)

      expect { post recipes_path, params: valid_recipe }.to change { gite.recipes.count }.by(1)
    end

    it "creates it in the first household where the account may, when the active one is a guest one" do
      select_household(paul)

      expect { post recipes_path, params: valid_recipe }.to change { case_household.recipes.count }.by(1)
    end

    it "shows the household chosen again when the recipe is refused" do
      post recipes_path, params: { household_id: gite.id, recipe: { name: "" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.at_css("select[name=household_id] option[selected]").text).to eq("Le Gîte")
    end

    it "answers 403 for a household where the account is a guest" do
      expect { post recipes_path, params: valid_recipe.merge(household_id: paul.id) }.not_to change(Recipe, :count)

      expect(response).to have_http_status(:forbidden)
    end

    it "answers 404 for a household out of the account's scope" do
      expect { post recipes_path, params: valid_recipe.merge(household_id: stranger.id) }
        .not_to change(Recipe, :count)

      expect(response).to have_http_status(:not_found)
    end

    it "answers 403 when the only household of the account is one where it is a guest" do
      guest = create(:user)
      create(:household_member, user: guest, household: paul, role: :guest)
      delete session_path
      post session_path, params: { email: guest.email, password: "passwordpassword" }

      get new_recipe_path

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "the transcription of a new recipe" do
    it "fills the draft, by default for the active household" do
      post recipe_transcription_path, params: { text: "Gratin\n\nIngrédients\n3 chouchous" }, as: :turbo_stream

      expect(response).to have_http_status(:ok)
    end

    it "fills the draft for the first household where the account may add one, when the active one is a guest one" do
      select_household(paul)

      post recipe_transcription_path, params: { text: "Gratin\n\nIngrédients\n3 chouchous" }, as: :turbo_stream

      expect(response).to have_http_status(:ok)
    end

    it "answers 403 for a household where the account is a guest" do
      post recipe_transcription_path, params: { text: "Gratin", household_id: paul.id }, as: :turbo_stream

      expect(response).to have_http_status(:forbidden)
    end

    it "answers 404 for a household out of the account's scope" do
      post recipe_transcription_path, params: { text: "Gratin", household_id: stranger.id }, as: :turbo_stream

      expect(response).to have_http_status(:not_found)
    end

    it "accepts a household where the account may add a recipe" do
      post recipe_transcription_path, params: { text: "Gratin", household_id: gite.id }, as: :turbo_stream

      expect(response).to have_http_status(:ok)
    end
  end

  describe "the missing ingredients" do
    let(:recipe) { create(:recipe, household: gite, servings: 4, ingredients: "400 g de riz\n2 tomates") }

    def addition_forms
      response.parsed_body.css("form[action='#{recipe_shopping_addition_path(recipe)}']")
    end

    it "sends the page the household it was drawn for, and says where they go" do
      get recipe_path(recipe)

      form = addition_forms.first
      expect(form.at_css("input[name=household_id]")["value"]).to eq(case_household.id.to_s)
      expect(form.text.squish).to include("Dans la liste de La Case, où tu es.")
    end

    it "says nothing of the list for a single household" do
      solo = create(:user, :with_household)
      own = create(:recipe, household: solo.households.sole, ingredients: "2 tomates")
      delete session_path
      post session_path, params: { email: solo.email, password: "passwordpassword" }

      get recipe_path(own)

      expect(response.body).not_to include("où tu es")
    end

    it "adds them to the shopping list of the active household, not to the one of the recipe" do
      expect do
        post recipe_shopping_addition_path(recipe),
             params: { servings: "4", all: "1", household_id: case_household.id }
      end.to change { case_household.shopping_items.listed.count }.by(2)

      expect(gite.shopping_items).to be_empty
      expect(flash[:undo_recipe_addition][:household_id]).to eq(case_household.id)
    end

    it "tags the articles already in the list of the active household, not those of the recipe's" do
      create(:shopping_item, household: case_household, name: "Riz")
      create(:shopping_item, household: gite, name: "Tomate")

      get recipe_path(recipe)

      rows = response.parsed_body.css("form li").map { |row| row.text.squish }
      expect(rows).to eq([ "400 g de riz déjà dans les courses", "2 tomates" ])
    end

    it "takes the addition back from the household it went to" do
      item = create(:shopping_item, household: case_household, name: "Riz")

      post recipe_shopping_addition_path(recipe),
           params: { _method: "delete", item_ids: [ item.id ], household_id: case_household.id }

      expect(case_household.shopping_items.listed).to be_empty
    end

    it "answers 404 for a household out of the account's scope" do
      post recipe_shopping_addition_path(recipe), params: { servings: "4", all: "1", household_id: stranger.id }

      expect(response).to have_http_status(:not_found)
      expect(stranger.shopping_items).to be_empty
    end

    context "when the active household is one where the shopping list is closed to the account" do
      before { select_household(paul) }

      it "has no box and no button" do
        get recipe_path(recipe)

        expect(addition_forms).to be_empty
        expect(response.parsed_body.css("input[type=checkbox]")).to be_empty
        expect(response.body).not_to include("Tout ajouter")
        expect(response.parsed_body.css("main li, [role=dialog] li").map { |row| row.text.squish })
          .to include("400 g de riz")
      end

      it "answers 403 to an addition" do
        post recipe_shopping_addition_path(recipe), params: { servings: "4", all: "1", household_id: paul.id }

        expect(response).to have_http_status(:forbidden)
        expect(paul.shopping_items).to be_empty
      end
    end
  end
end
