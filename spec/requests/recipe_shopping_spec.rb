require "rails_helper"

# The ingredients of a recipe for a number of people, and their way to the shopping list (ADR 0031, docs/conception/
# cuisine.md, §§ 4 and 5): scaled by the server, never another household's list, "Annuler" scoped to the household.
RSpec.describe "Recipe ingredients and shopping", type: :request do
  let(:user) { create(:user, :with_household, name: "Camille") }
  let(:household) { user.households.sole }
  let(:recipe) do
    create(
      :recipe,
      household:,
      servings: 4,
      ingredients: "400 g de riz\n2 tomates\n4 gousses d'ail\nsel, poivre\n1/4 citron\n2 à 3 oignons"
    )
  end

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def rows(servings = nil)
    get recipe_path(recipe, servings:)
    response.parsed_body.css("form li").map { |row| row.text.squish }
  end

  describe "portions" do
    it "shows the quantities of the recipe for its own number of people, with the stepper" do
      sign_in

      expect(rows).to eq(
        [ "400 g de riz", "2 tomates", "4 gousses d'ail", "sel, poivre", "0,5 citron arrondi", "2 à 3 oignons" ]
      )
      page = response.parsed_body
      expect(page.at_css("[role=group] strong").text).to eq("4 personnes")
      expect(page.at_css("a[aria-label='Une personne de moins']")["href"]).to eq(recipe_path(recipe, servings: 3))
      expect(page.at_css("a[aria-label='Une personne de plus']")["href"]).to eq(recipe_path(recipe, servings: 5))
      expect(page.css("[role=group] a").map { |link| link["data-turbo-frame"] }.uniq).to eq([ nil ])
    end

    it "stays in the dialog when the stepper is used from it" do
      sign_in

      get recipe_path(recipe, servings: 6), headers: { "Turbo-Frame" => "modal" }

      links = response.parsed_body.css("[role=group] a")
      expect(links.map { |link| link["data-turbo-frame"] }).to eq([ "modal", "modal" ])
    end

    it "recomputes the quantities on the server, in bold, rounded where needed, and leaves text lines alone" do
      sign_in

      expect(rows(6)).to eq(
        [ "600 g de riz", "3 tomates", "6 gousses d'ail", "sel, poivre", "0,5 citron arrondi", "2 à 3 oignons" ]
      )
      expect(rows(1)).to eq(
        [ "100 g de riz", "0,5 tomates", "1 gousse d'ail", "sel, poivre", "0,5 citron arrondi", "2 à 3 oignons" ]
      )
      expect(response.parsed_body.at_css("form li strong").text).to eq("100 g")
      expect(response.parsed_body.css("form li strong").size).to eq(4)
    end

    it "keeps the number between 1 and 50, and the recipe's own for anything unreadable" do
      sign_in

      get recipe_path(recipe, servings: 0)
      expect(response.parsed_body.at_css("[role=group] strong").text).to eq("1 personne")
      expect(response.parsed_body.at_css("a[aria-label='Une personne de moins']")).to be_nil
      get recipe_path(recipe, servings: 500)
      expect(response.parsed_body.at_css("[role=group] strong").text).to eq("50 personnes")
      expect(response.parsed_body.at_css("a[aria-label='Une personne de plus']")).to be_nil
      %w[-3 abc 2.5].each do |wrong|
        get recipe_path(recipe, servings: wrong)
        expect(response.parsed_body.at_css("[role=group] strong").text).to eq("4 personnes")
      end
    end

    it "tags the ingredients already in the shopping list, to buy or in the basket, not a cleared one" do
      create(:shopping_item, household:, name: "Riz")
      create(:shopping_item, :checked, household:, name: "Tomate")
      create(:shopping_item, :cleared, household:, name: "Ail")
      create(:shopping_item, name: "Citron")
      sign_in

      expect(rows).to eq(
        [
          "400 g de riz déjà dans les courses", "2 tomates déjà dans les courses", "4 gousses d'ail",
          "sel, poivre", "0,5 citron arrondi", "2 à 3 oignons"
        ]
      )
    end

    it "offers a box per line and the two buttons, sending the number of people" do
      sign_in

      get recipe_path(recipe, servings: 6)

      form = response.parsed_body.at_css("form[action='#{recipe_shopping_addition_path(recipe)}']")
      expect(form.css("input[type=checkbox][name='ingredient_indexes[]']").map { |box| box["value"] })
        .to eq([ "0", "1", "2", "3", "4", "5" ])
      expect(form.at_css("input[name=servings]")["value"]).to eq("6")
      expect(form.css("button").map { |button| button.text.squish }).to eq([ "Ajouter aux courses", "Tout ajouter" ])
      expect(form.at_css("button[name=all]")["value"]).to eq("1")
    end

    it "carries the number of people in the tabs, unless it is the recipe's own" do
      sign_in

      get recipe_path(recipe, servings: 6)
      expect(response.parsed_body.css("nav[aria-label='Parties de la recette'] a").map { |tab| tab["href"] }).to eq(
        [
          recipe_path(recipe, servings: 6),
          recipe_path(recipe, tab: "steps", servings: 6),
          recipe_path(recipe, tab: "notes", servings: 6),
          recipe_path(recipe, tab: "infos", servings: 6)
        ]
      )
      get recipe_path(recipe, tab: "steps", servings: 6)
      expect(response.parsed_body.css("nav[aria-label='Parties de la recette'] a").map { |tab| tab["href"] }.uniq.size).to eq(4)
      get recipe_path(recipe)
      expect(response.parsed_body.css("nav[aria-label='Parties de la recette'] a").map { |tab| tab["href"] }).to eq(
        [
          recipe_path(recipe),
          recipe_path(recipe, tab: "steps"),
          recipe_path(recipe, tab: "notes"),
          recipe_path(recipe, tab: "infos")
        ]
      )
    end

    it "gives the button the labels it shows by the number of boxes ticked" do
      sign_in

      get recipe_path(recipe)

      form = response.parsed_body.at_css("form[data-controller=recipe-missing]")
      expect(form["data-recipe-missing-none-value"]).to eq("Ajouter aux courses")
      expect(form["data-recipe-missing-one-value"]).to eq("Ajouter 1 manquant aux courses")
      expect(form["data-recipe-missing-many-value"]).to eq("Ajouter {count} manquants aux courses")
      expect(form.css("input[type=checkbox]").map { |box| box["data-recipe-missing-target"] }.uniq).to eq([ "box" ])
    end

    it "offers nothing to add for a recipe without ingredients" do
      sign_in

      get recipe_path(create(:recipe, household:, ingredients: nil))

      expect(response.body).to include("Aucun ingrédient pour l&#39;instant.")
      expect(response.parsed_body.at_css("form[action*='courses']")).to be_nil
    end
  end

  describe "adding to the shopping list" do
    it "adds the ticked ingredients for the people wanted, tells what was already there and offers to undo" do
      create(:shopping_item, household:, name: "Riz", quantity: "2 kg")
      sign_in

      post recipe_shopping_addition_path(recipe), params: { servings: "8", ingredient_indexes: [ "0", "1", "3" ] }

      expect(response).to redirect_to(recipes_path)
      expect(flash[:notice]).to eq("2 ingrédients dans les courses. Déjà dans les courses : riz.")
      expect(household.shopping_items.listed.order(:id).map { |item| [ item.name, item.quantity ] })
        .to eq([ [ "Riz", "2 kg" ], [ "Tomates", "4" ], [ "Sel, poivre", nil ] ])
      added_ids = household.shopping_items.where(name: [ "Tomates", "Sel, poivre" ]).order(:id).pluck(:id)
      expect(flash[:undo_recipe_addition])
        .to eq(recipe_id: recipe.id, household_id: household.id, item_ids: added_ids)

      follow_redirect!
      undo = response.parsed_body.at_css("#toasts form[action='#{recipe_shopping_addition_path(recipe)}']")
      expect(undo.at_css("input[name=_method]")["value"]).to eq("delete")
      expect(undo.css("input[name='item_ids[]']").map { |field| field["value"].to_i }).to match_array(added_ids)
    end

    it "adds every line with 'Tout ajouter'" do
      sign_in

      post recipe_shopping_addition_path(recipe), params: { servings: "4", all: "1" }

      expect(household.shopping_items.listed.pluck(:name))
        .to contain_exactly("Riz", "Tomates", "Ail", "Sel, poivre", "Citron", "2 à 3 oignons")
      expect(flash[:notice]).to eq("6 ingrédients dans les courses.")
    end

    it "says only what was already there when everything was, without an undo" do
      create(:shopping_item, household:, name: "Riz")
      create(:shopping_item, :checked, household:, name: "Tomate")
      sign_in

      post recipe_shopping_addition_path(recipe), params: { servings: "4", ingredient_indexes: [ "0", "1" ] }

      expect(flash[:notice]).to eq("Déjà dans les courses : riz, tomates.")
      expect(flash[:undo_recipe_addition]).to be_nil
    end

    it "names an ingredient refused for its length and adds the others" do
      long = create(:recipe, household:, servings: 4, ingredients: "2 #{'a' * 101}\n3 pommes")
      sign_in

      post recipe_shopping_addition_path(long), params: { servings: "4", all: "1" }

      expect(flash[:notice]).to eq("1 ingrédient dans les courses. Nom trop long, non ajouté : #{'a' * 101}.")
      expect(household.shopping_items.pluck(:name)).to eq([ "Pommes" ])
    end

    it "asks to tick something when nothing is, back on the sheet with the same number of people" do
      sign_in

      post recipe_shopping_addition_path(recipe), params: { servings: "6" }

      expect(response).to redirect_to(recipe_path(recipe, servings: 6))
      expect(flash[:alert]).to eq("Coche au moins un ingrédient.")
      post recipe_shopping_addition_path(recipe), params: { servings: "6", ingredient_indexes: [ "abc", "40" ] }
      expect(flash[:alert]).to eq("Coche au moins un ingrédient.")
      expect(household.shopping_items).to be_empty
    end

    it "keeps the number of people within bounds" do
      sign_in

      post recipe_shopping_addition_path(recipe), params: { servings: "9999", ingredient_indexes: [ "1" ] }

      expect(household.shopping_items.sole.quantity).to eq("25")
    end

    it "redirects a visitor to the sign in form" do
      post recipe_shopping_addition_path(recipe), params: { all: "1" }

      expect(response).to redirect_to(new_session_path)
      expect(ShoppingItem.count).to eq(0)
    end

    it "refuses another household's recipe, and a guest" do
      secret = create(:recipe, ingredients: "2 tomates")
      sign_in

      post recipe_shopping_addition_path(secret), params: { all: "1" }
      expect(response).to have_http_status(:not_found)
      expect(ShoppingItem.count).to eq(0)

      guest = create(:household_member, household:, role: :guest, guest_full_access: true).user
      sign_in(guest)
      post recipe_shopping_addition_path(recipe), params: { all: "1" }
      expect(response).to have_http_status(:not_found)
      expect(ShoppingItem.count).to eq(0)
    end
  end

  describe "answered by Turbo Streams, the dialog staying open" do
    let(:stream) { { "Accept" => "text/vnd.turbo-stream.html" } }

    def block
      Nokogiri::HTML5.fragment(response.body).at_css("turbo-stream[action=replace][target=recipe-ingredients] template")
    end

    it "replaces the ingredients block: same number of people, boxes cleared, badges and message up to date" do
      create(:shopping_item, household:, name: "Riz")
      sign_in

      post recipe_shopping_addition_path(recipe), params: { servings: "6", ingredient_indexes: [ "0", "1" ] },
                                                  headers: stream

      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(response).to have_http_status(:ok)
      panel = block.at_css("#recipe-ingredients")
      expect(panel.at_css("[role=status]").text.squish).to eq("1 ingrédient dans les courses. Déjà dans les courses : riz. Annuler")
      expect(panel.at_css("[role=group] strong").text).to eq("6 personnes")
      expect(panel.css("input[type=checkbox][checked]")).to be_empty
      expect(panel.css("li").map { |row| row.text.squish }.first(2))
        .to eq([ "600 g de riz déjà dans les courses", "3 tomates déjà dans les courses" ])
      added = household.shopping_items.find_by!(name: "Tomates")
      undo = panel.at_css("[role=status] form")
      expect(undo["action"]).to eq(recipe_shopping_addition_path(recipe))
      expect(undo["data-turbo-frame"]).to be_nil
      expect(undo.css("input[name='item_ids[]']").map { |field| field["value"].to_i }).to eq([ added.id ])
      expect(undo.at_css("input[name=servings]")["value"]).to eq("6")
      expect(flash[:notice]).to be_nil
    end

    it "keeps the dialog's frame for the forms of the block when it is asked in it" do
      sign_in

      post recipe_shopping_addition_path(recipe), params: { all: "1" }, headers: stream.merge("Turbo-Frame" => "modal")

      panel = block.at_css("#recipe-ingredients")
      expect(panel.css("[role=group] a").map { |link| link["data-turbo-frame"] }).to eq([ "modal", "modal" ])
      expect(panel.at_css("form[data-controller=recipe-missing]")["data-turbo-frame"]).to eq("modal")
      expect(panel.at_css("[role=status] form")["data-turbo-frame"]).to eq("modal")
    end

    it "says to tick something in the block, without leaving the sheet" do
      sign_in

      post recipe_shopping_addition_path(recipe), params: { servings: "6" }, headers: stream

      expect(response).to have_http_status(:ok)
      expect(block.at_css("[role=alert]").text.squish).to eq("Coche au moins un ingrédient.")
      expect(block.at_css("[role=group] strong").text).to eq("6 personnes")
      expect(household.shopping_items).to be_empty
    end

    it "answers an undo with the block again, the articles gone, the message and no more undo" do
      sign_in
      post recipe_shopping_addition_path(recipe), params: { ingredient_indexes: [ "0" ] }
      ids = household.shopping_items.pluck(:id)

      delete recipe_shopping_addition_path(recipe), params: { item_ids: ids, servings: "6" }, headers: stream

      expect(household.shopping_items).to be_empty
      expect(block.at_css("[role=status]").text.squish).to eq("1 ingrédient retiré des courses.")
      expect(block.at_css("[role=status] form")).to be_nil
      expect(block.at_css("[role=group] strong").text).to eq("6 personnes")
      expect(block.css("li").first.text.squish).to eq("600 g de riz")
    end
  end

  describe "undoing" do
    it "takes out what the addition created, only what is still to buy, and only in the household" do
      sign_in
      post recipe_shopping_addition_path(recipe), params: { servings: "4", ingredient_indexes: [ "0", "1", "3" ] }
      ids = household.shopping_items.where(name: [ "Riz", "Tomates", "Sel, poivre" ]).pluck(:id)
      household.shopping_items.find_by!(name: "Tomates").update!(checked_at: Time.current)
      foreign = create(:shopping_item, name: "Lait")

      delete recipe_shopping_addition_path(recipe), params: { item_ids: ids + [ foreign.id ] }

      expect(response).to redirect_to(recipes_path)
      expect(flash[:notice]).to eq("2 ingrédients retirés des courses.")
      expect(household.shopping_items.pluck(:name)).to contain_exactly("Tomates")
      expect(foreign.reload).to be_persisted
    end

    it "says there was nothing to take out, without ids too" do
      sign_in

      delete recipe_shopping_addition_path(recipe)

      expect(flash[:notice]).to eq("Rien à retirer : ils ont déjà été achetés ou retirés.")
    end

    it "refuses another household's recipe, a guest and a visitor" do
      secret = create(:recipe)
      mine = create(:shopping_item, household:, name: "Lait")
      delete recipe_shopping_addition_path(recipe), params: { item_ids: [ mine.id ] }
      expect(response).to redirect_to(new_session_path)

      sign_in
      delete recipe_shopping_addition_path(secret), params: { item_ids: [ mine.id ] }
      expect(response).to have_http_status(:not_found)

      guest = create(:household_member, household:, role: :guest, guest_full_access: true).user
      sign_in(guest)
      delete recipe_shopping_addition_path(recipe), params: { item_ids: [ mine.id ] }
      expect(response).to have_http_status(:not_found)
      expect(mine.reload).to be_persisted
    end
  end
end
