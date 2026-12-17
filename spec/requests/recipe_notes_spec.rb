require "rails_helper"

# The Notes tab of a recipe (ADR 0031, docs/conception/cuisine.md, §§ 3 and 9): the notes (comments, ADR 0026), the
# opinion of each member, "faite le". Members only, never a guest nor another household; every gesture answers in
# place, with the panel of the tab (Turbo Stream).
RSpec.describe "Recipe notes, opinions and cookings", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, :with_household, name: "Camille") }
  let(:household) { user.households.sole }
  let(:recipe) { create(:recipe, household:, name: "Rougail saucisses") }
  let(:stream) { { "Accept" => "text/vnd.turbo-stream.html", "Turbo-Frame" => "modal" } }

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def member_of_household(role: :member, **attributes)
    create(:household_member, household:, role:, **attributes).user
  end

  def panel_text
    response.parsed_body.at_css("#recipe-notes").text.squish
  end

  describe "the sheet" do
    it "shows the notes newest first, the opinions of the household and when it was cooked" do
      create(:comment, subject: recipe, author: user, body: "Moins de piment", created_at: 2.days.ago)
      create(:comment, subject: recipe, author: member_of_household, body: "Les enfants adorent")
      member = member_of_household
      member.update!(name: "Léo")
      create(:recipe_rating, recipe:, user:, value: 2)
      create(:recipe_rating, recipe:, user: member, value: 0)
      create(:recipe_cooking, recipe:, cooked_by: user, cooked_on: Date.new(2026, 12, 2))
      create(:recipe_cooking, recipe:, cooked_by: user, cooked_on: Date.new(2026, 11, 20))
      sign_in

      get recipe_path(recipe, tab: "notes", servings: 6)

      notes = response.parsed_body.css("#recipe-notes article .break-words")
      expect(notes.map { |note| note.text.squish }).to eq([ "Les enfants adorent", "Moins de piment" ])
      expect(panel_text).to include("Camille On adore", "Léo Bof", "Déjà faite 2 fois, la dernière le 2 décembre")
      expect(response.parsed_body.at_css("#recipe-cooked-line").text).to eq("Faite le 2 déc.")
      expect(response.parsed_body.at_css("button[aria-pressed=true]").text).to eq("On adore")
      expect(response.parsed_body.at_css("textarea")["placeholder"]).to eq("Ex. Sans piment, ça marche aussi")
      expect(response.parsed_body.at_css("nav a[aria-current=page]").text.squish).to eq("Notes")
      expect(response.parsed_body.at_css("input[name=return_to]")["value"])
        .to eq("/recettes/#{recipe.id}?servings=6&tab=notes")
    end

    it "says never cooked, no opinion yet, and offers no photo for a note" do
      sign_in

      get recipe_path(recipe, tab: "notes")

      expect(panel_text).to include("Pas encore goûtée", "Jamais encore", "Pas encore de note")
      expect(response.parsed_body.at_css("#recipe-cooked-line").text).to eq("Jamais faite")
      expect(response.parsed_body.at_css("input[type=file]")).to be_nil
    end

    it "lists the members and managers, not the guests nor the places still reserved" do
      member_of_household(role: :guest)
      create(:invitation, household_member: build(:household_member, household:, user: nil))
      sign_in

      get recipe_path(recipe, tab: "notes")

      names = response.parsed_body.css("#recipe-notes section:nth-of-type(2) li span.font-extrabold").map(&:text)
      expect(names).to eq([ "Camille" ])
    end

    it "refuses a guest and another household" do
      sign_in(member_of_household(role: :guest, guest_full_access: true))
      get recipe_path(recipe, tab: "notes")
      expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)

      sign_in(create(:user, :with_household))
      get recipe_path(recipe, tab: "notes")
      expect(response).to have_http_status(:not_found)
    end

    it "shows the average card figures in the list" do
      create(:recipe_rating, recipe:, user:, value: 2)
      create(:recipe_rating, recipe:, user: member_of_household, value: 2)
      create(:comment, subject: recipe)
      create(:comment, subject: recipe)
      create(:comment, subject: recipe)
      sign_in

      get recipes_path

      expect(response.parsed_body.at_css("##{ActionView::RecordIdentifier.dom_id(recipe)}").text.squish)
        .to include("2 adorent, 3 notes")
    end
  end

  describe "notes" do
    it "adds one and answers with the panel and the head, in place" do
      sign_in

      post recipe_comments_path(recipe), params: { comment: { body: "Sans piment" } }, headers: stream

      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(recipe.comments.sole).to have_attributes(body: "Sans piment", author: user, household:, photo: nil)
      expect(response.body).to include("recipe-notes", "recipe-cooked-line", "Sans piment", "Note ajoutée.")
    end

    it "never keeps a photo on a note" do
      sign_in

      post recipe_comments_path(recipe),
           params: { comment: { body: "Avec photo", photo: Rack::Test::UploadedFile.new(file_fixture("plant.png")) } },
           headers: stream

      expect(recipe.comments.sole.photo).to be_nil
      expect(Photo.count).to eq(0)
    end

    it "redirects to the sheet without Turbo Stream" do
      sign_in

      post recipe_comments_path(recipe),
           params: { comment: { body: "Sans piment" }, return_to: recipe_path(recipe, servings: 6) }

      expect(response).to redirect_to(recipe_path(recipe, servings: 6))
    end

    it "says a blank note is refused, in the panel" do
      sign_in

      post recipe_comments_path(recipe), params: { comment: { body: "  " } }, headers: stream

      expect(response.body).to include("role=\"alert\"")
      expect(recipe.comments).to be_empty
    end

    it "refuses a guest and a recipe of another household" do
      sign_in(member_of_household(role: :guest, guest_full_access: true))
      post recipe_comments_path(recipe), params: { comment: { body: "Coucou" } }
      expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)

      sign_in(create(:user, :with_household))
      post recipe_comments_path(recipe), params: { comment: { body: "Coucou" } }
      expect(response).to have_http_status(:not_found)
      expect(Comment.count).to eq(0)
    end

    it "lets each edit and delete their own, and a manager delete the others" do
      member = member_of_household
      note = create(:comment, subject: recipe, author: member, body: "De Léo")
      sign_in(member_of_household)

      expect { delete comment_path(note), headers: stream }.not_to change(Comment, :count)
      patch comment_path(note), params: { comment: { body: "Piraté" } }, headers: stream
      expect(note.reload.body).to eq("De Léo")

      sign_in(member)
      patch comment_path(note), params: { comment: { body: "Mieux" } }, headers: stream
      expect(note.reload.body).to eq("Mieux")
      expect(response.media_type).to eq("text/vnd.turbo-stream.html")

      sign_in(user)
      expect { delete comment_path(note), headers: stream }.to change(Comment, :count).by(-1)
      expect(response.body).to include("Note supprimée.")
    end

    it "keeps a note as it is when its edit is blank, and says so in the panel" do
      note = create(:comment, subject: recipe, author: user, body: "Sans piment")
      sign_in

      patch comment_path(note), params: { comment: { body: "   " } }, headers: stream

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(response.body).to include("recipe-notes", "role=\"alert\"", "Sans piment")
      expect(note.reload.body).to eq("Sans piment")
    end

    it "asks the confirmation of a note, and stays in the dialog to delete it" do
      create(:comment, subject: recipe, author: user)
      sign_in

      get recipe_path(recipe, tab: "notes")

      form = response.parsed_body.at_css("#recipe-notes form[action^='/comments/']")
      expect(form["data-turbo-frame"]).to eq("modal")
      expect(form["data-turbo-confirm"]).to eq("Supprimer cette note ?")
    end

    it "edits a note in place: its form stays in the dialog" do
      note = create(:comment, subject: recipe, author: user)
      sign_in

      get edit_comment_path(note)

      expect(response.parsed_body.at_css("form")["data-turbo-frame"]).to eq("modal")
    end
  end

  describe "opinions" do
    it "gives one, then changes it: one per member" do
      sign_in

      put recipe_rating_path(recipe), params: { value: "2" }, headers: stream
      put recipe_rating_path(recipe), params: { value: "0" }, headers: stream

      expect(recipe.ratings.sole).to have_attributes(user:, value: 0)
      expect(response.body).to include("Ton avis est enregistré.", "Camille", "Bof")
    end

    it "keeps the opinions of the members apart" do
      other = member_of_household
      sign_in
      put recipe_rating_path(recipe), params: { value: "2" }, headers: stream

      sign_in(other)
      put recipe_rating_path(recipe), params: { value: "1" }, headers: stream

      expect(recipe.ratings.pluck(:user_id, :value)).to contain_exactly([ user.id, 2 ], [ other.id, 1 ])
    end

    it "refuses an opinion that does not exist" do
      sign_in

      [ "3", "-1", "abc", "" ].each { |value| put recipe_rating_path(recipe), params: { value: }, headers: stream }

      expect(recipe.ratings).to be_empty
      expect(response.body).to include("Cet avis n&#39;existe pas.")
    end

    it "refuses a guest, a read-only guest and another household" do
      [ member_of_household(role: :guest, guest_full_access: true), create(:user, :with_household) ].each do |outsider|
        sign_in(outsider)
        put recipe_rating_path(recipe), params: { value: "2" }, headers: stream
      end

      expect(recipe.ratings).to be_empty
    end
  end

  describe "cookings" do
    it "marks it cooked today, in the time zone of the household, once a day per member" do
      travel_to Time.utc(2026, 12, 15, 21, 30) do # already the 16th at 01:30 in Réunion
        sign_in

        2.times { post recipe_cooking_path(recipe), headers: stream }

        expect(recipe.cookings.sole).to have_attributes(cooked_by: user, cooked_on: Date.new(2026, 12, 16))
        expect(response.body).to include("Faite le 16 déc.", "1 fois, la dernière le 16 décembre")
      end
    end

    it "counts each member and each day" do
      other = member_of_household
      sign_in
      post recipe_cooking_path(recipe), headers: stream
      sign_in(other)
      post recipe_cooking_path(recipe), headers: stream
      travel_to(2.days.from_now) { post recipe_cooking_path(recipe), headers: stream }

      expect(recipe.cookings.count).to eq(3)
    end

    it "refuses a guest and another household" do
      [ member_of_household(role: :guest, guest_full_access: true), create(:user, :with_household) ].each do |outsider|
        sign_in(outsider)
        post recipe_cooking_path(recipe), headers: stream
      end

      expect(recipe.cookings).to be_empty
    end
  end

  describe "the idea of the evening" do
    def cooked(name, on:, ratings: [ 2 ])
      create(:recipe, household:, name:).tap do |each|
        create(:recipe_cooking, recipe: each, cooked_on: on)
        ratings.each { |value| create(:recipe_rating, recipe: each, value:) }
      end
    end

    it "is hidden without any candidate" do
      create(:recipe, household:)
      sign_in

      get recipes_path

      expect(response.body).not_to include("Qu&#39;est-ce qu&#39;on mange ce soir ?")
    end

    it "proposes the one cooked the longest ago, and the next one for 'Une autre idée', round and round" do
      cooked("Rougail", on: 3.weeks.ago.to_date, ratings: [ 2, 2 ])
      cooked("Gratin", on: 10.days.ago.to_date, ratings: [ 1 ])
      sign_in

      get recipes_path
      idea = response.parsed_body.at_css("#recipe-idea").parent
      expect(idea.text.squish).to include("Rougail", "2 membres l'adorent, pas faite depuis 3 semaines.")
      expect(idea.at_css("a[href='#{recipe_path(Recipe.find_by!(name: 'Rougail'))}']").text).to eq("Voir la recette")
      expect(idea.at_css("a[href='#{recipes_path(idea: 1)}']").text).to eq("Une autre idée")

      get recipes_path(idea: 1)
      expect(response.parsed_body.at_css("#recipe-idea").parent.text.squish)
        .to include("Gratin", "Le foyer l'aime bien, pas faite depuis 1 semaine.")

      get recipes_path(idea: 2)
      expect(response.parsed_body.at_css("#recipe-idea").parent.text).to include("Rougail")
      get recipes_path(idea: "abc")
      expect(response.parsed_body.at_css("#recipe-idea").parent.text).to include("Rougail")
    end

    it "says 'moins d'une semaine' for a recipe cooked a few days ago" do
      cooked("Gratin", on: 2.days.ago.to_date)
      sign_in

      get recipes_path

      expect(response.body).to include("pas faite depuis moins d&#39;une semaine.")
    end

    it "gives the idea as the subtitle of the poster of the wall, else the count" do
      create(:recipe, household:, name: "Tarte")
      sign_in
      get root_path
      expect(response.parsed_body.at_css("[data-section=kitchen]").text.squish).to include("1 recette")

      cooked("Rougail", on: 3.weeks.ago.to_date)
      get root_path
      expect(response.parsed_body.at_css("[data-section=kitchen]").text.squish).to include("Idée : Rougail")
    end
  end

  describe "the list" do
    it "sends what the page searches, filters and sorts on, in the order of the favorites" do
      create(:recipe, household:, name: "Écrevisses", ingredients: "Écrevisses\nbeurre", vegetarian: false)
      loved = create(
        :recipe,
        household:,
        name: "Gratin",
        course: "dessert",
        difficulty: "medium",
        prep_minutes: 20,
        cook_minutes: 10,
        vegetarian: true
      )
      create(:recipe_rating, recipe: loved, user:, value: 2)
      create(:recipe_cooking, recipe: loved, cooked_on: Date.new(2026, 12, 2))
      sign_in

      get recipes_path

      cards = response.parsed_body.css("[data-recipe-list-target=card]")
      expect(cards.map { |card| card["data-name"] }).to eq([ "gratin", "ecrevisses" ])
      expect(cards.first.attributes.transform_values(&:value)).to include(
        "data-search-text" => "gratin",
        "data-course" => "dessert",
        "data-minutes" => "30",
        "data-easy" => "false",
        "data-vegetarian" => "true",
        "data-average" => "2.0",
        "data-last-cooked" => "2026-12-02",
        "data-position" => "0"
      )
      expect(cards.last["data-search-text"]).to eq("ecrevisses ecrevisses beurre")
      expect(cards.last["data-average"]).to be_nil
      expect(response.parsed_body.at_css("[data-recipe-list-target=count]").text).to eq("2")
    end
  end

  describe "deleting a recipe" do
    it "tells how many notes go with it, and takes them, the opinions and the days with it" do
      create(:comment, subject: recipe, author: user)
      create(:comment, subject: recipe, author: user)
      create(:recipe_rating, recipe:, user:)
      create(:recipe_cooking, recipe:)
      sign_in

      get edit_recipe_path(recipe)
      expect(response.body).to include("Ses 2 notes et les avis du foyer disparaissent aussi.")

      expect { delete recipe_path(recipe) }
        .to change(Comment, :count).by(-2)
        .and change(RecipeRating, :count).by(-1)
        .and change(RecipeCooking, :count).by(-1)
    end

    it "says 'sa note' for one, and nothing of the notes for none" do
      create(:comment, subject: recipe, author: user)
      sign_in

      get edit_recipe_path(recipe)
      expect(response.body).to include("Sa note et les avis du foyer disparaissent aussi.")

      recipe.comments.destroy_all
      get edit_recipe_path(recipe)
      expect(response.body).to include("Les avis du foyer disparaissent aussi.")
    end
  end
end
