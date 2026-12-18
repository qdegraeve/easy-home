require "rails_helper"

# The kitchen opened to a guest (docs/conception/plusieurs-foyers.md, § 6): during their period they see the recipes of
# the household, give their opinion, note "faite" and write notes, unless read only (ADR 0024); they never add, change
# nor delete a recipe. Without the option, or out of the period, the kitchen of that household is closed.
RSpec.describe "Recipes for a guest", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household, name: "Chez Paul") }
  let!(:manager) { create(:household_member, household:, role: :manager) }
  let(:guest) { create(:household_member, household:, role: :guest) }
  let!(:recipe) { create(:recipe, household:, name: "Cari de Paul") }
  let(:stream) { { "Accept" => "text/vnd.turbo-stream.html", "Turbo-Frame" => "modal" } }

  def give(**access)
    Members::SetGuestAccess.new.call(member: guest, params: access)
    post session_path, params: { email: guest.user.email, password: "passwordpassword" }
  end

  def page
    response.parsed_body
  end

  it "shows the recipes of the household, with their sheet, and the section Cuisine" do
    give(kitchen_access: "1")

    get recipes_path
    expect(response).to have_http_status(:ok)
    expect(page.text).to include("Cari de Paul")
    expect(page.css("nav[aria-label=Sections] a").map { |tab| tab.text.squish }).to include("Cuisine")

    get recipe_path(recipe)
    expect(response).to have_http_status(:ok)
    expect(page.at_css("a[href='#{edit_recipe_path(recipe)}']")).to be_nil
  end

  it "shows no button to add a recipe" do
    give(kitchen_access: "1")

    get recipes_path

    expect(page.at_css("a[href='#{new_recipe_path}']")).to be_nil
  end

  it "lets the guest give their opinion, note the recipe cooked and write, edit and delete a note" do
    give(kitchen_access: "1")

    get recipe_path(recipe, tab: "notes")
    expect(page.css("#recipe-notes button").map { |button| button.text.squish })
      .to include("On adore", "On aime", "Bof", "On l'a faite aujourd'hui")

    put recipe_rating_path(recipe), params: { value: 2 }, headers: stream
    post recipe_cooking_path(recipe), headers: stream
    post recipe_comments_path(recipe), params: { comment: { body: "Très bon" } }, headers: stream
    note = recipe.comments.sole

    expect(response).to have_http_status(:ok)
    expect(recipe.ratings.sole).to have_attributes(user: guest.user, value: 2)
    expect(recipe.cookings.sole.cooked_by).to eq(guest.user)
    expect(note).to have_attributes(author: guest.user, body: "Très bon")

    patch comment_path(note), params: { comment: { body: "Excellent" } }, headers: stream
    expect(note.reload.body).to eq("Excellent")
    delete comment_path(note), headers: stream
    expect(recipe.comments).to be_empty
  end

  it "never lets the guest add, change nor delete a recipe, nor choose the household for a new one" do
    give(kitchen_access: "1")

    get new_recipe_path
    expect(response).to have_http_status(:forbidden)
    post recipes_path, params: { household_id: household.id, recipe: { name: "Intrus", course: "main" } }
    expect(response).to have_http_status(:forbidden)
    get edit_recipe_path(recipe)
    expect(response).to have_http_status(:forbidden)
    patch recipe_path(recipe), params: { recipe: { name: "Changée" } }
    expect(response).to have_http_status(:forbidden)
    delete recipe_path(recipe)
    expect(response).to have_http_status(:forbidden)

    expect(household.recipes).to eq([ recipe ])
    expect(recipe.reload.name).to eq("Cari de Paul")
  end

  it "lets a read-only guest see the recipes and their notes, nothing more" do
    create(:comment, subject: recipe, author: manager.user, body: "Moins de piment")
    give(kitchen_access: "1", read_only: "1")

    get recipe_path(recipe, tab: "notes")
    expect(response).to have_http_status(:ok)
    expect(page.at_css("#recipe-notes").text).to include("Moins de piment")
    expect(page.at_css("#recipe-notes textarea")).to be_nil
    expect(page.css("#recipe-notes button")).to be_empty

    put recipe_rating_path(recipe), params: { value: 2 }, headers: stream
    expect(response).to have_http_status(:forbidden)
    post recipe_cooking_path(recipe), headers: stream
    expect(response).to have_http_status(:forbidden)
    post recipe_comments_path(recipe), params: { comment: { body: "Hop" } }, headers: stream
    expect(response).to have_http_status(:forbidden)
    expect(recipe.ratings).to be_empty
    expect(recipe.cookings).to be_empty
    expect(recipe.comments.count).to eq(1)
  end

  it "closes the kitchen outside the period, even the notes" do
    give(kitchen_access: "1", ends_on: (Time.zone.today - 1).to_s)

    get recipe_path(recipe)
    expect(response).to have_http_status(:not_found)
    get recipe_cooking_mode_path(recipe)
    expect(response).to have_http_status(:not_found)
    put recipe_rating_path(recipe), params: { value: 2 }, headers: stream
    expect(response).to have_http_status(:not_found)
    post recipe_comments_path(recipe), params: { comment: { body: "Hop" } }, headers: stream
    expect(response).to have_http_status(:not_found)
    get recipes_path
    expect(page.text).not_to include("Cari de Paul")
  end

  it "opens the kitchen on its first day and closes it after the last" do
    give(kitchen_access: "1", starts_on: "2026-12-20", ends_on: "2027-01-05")

    travel_to(Time.zone.local(2026, 12, 19, 12)) { get recipe_path(recipe) }
    expect(response).to have_http_status(:not_found)
    travel_to(Time.zone.local(2026, 12, 20, 12)) { get recipe_path(recipe) }
    expect(response).to have_http_status(:ok)
    travel_to(Time.zone.local(2027, 1, 6, 12)) { get recipe_path(recipe) }
    expect(response).to have_http_status(:not_found)
  end

  it "keeps the kitchen closed to a guest without it, given everything else" do
    give(full_access: "1", shopping_access: "1")

    get recipe_path(recipe)
    expect(response).to have_http_status(:not_found)
    get recipes_path
    expect(response).to have_http_status(:forbidden)
  end

  it "keeps closed the recipes of another household where the guest has no kitchen, given one elsewhere" do
    other = create(:household, name: "Chez Lou")
    create(:household_member, household: other, role: :manager)
    create(:household_member, user: guest.user, household: other, role: :guest)
    hidden = create(:recipe, household: other, name: "Gratin de Lou")
    give(kitchen_access: "1")

    get recipes_path
    expect(page.text).to include("Cari de Paul")
    expect(page.text).not_to include("Gratin de Lou")
    get recipe_path(hidden)
    expect(response).to have_http_status(:not_found)
    put recipe_rating_path(hidden), params: { value: 2 }, headers: stream
    expect(response).to have_http_status(:not_found)
  end

  it "notes the recipe cooked from the cooking mode for a guest, not for a read-only one" do
    recipe.update!(steps: "Cuire")
    give(kitchen_access: "1")

    get recipe_cooking_mode_path(recipe)
    expect(response).to have_http_status(:ok)
    post recipe_cooking_mode_path(recipe)
    expect(recipe.cookings.sole.cooked_by).to eq(guest.user)

    guest.update!(guest_read_only: true)
    post recipe_cooking_mode_path(recipe)
    expect(response).to have_http_status(:forbidden)
    expect(recipe.cookings.count).to eq(1)
  end

  it "never lets the guest change nor delete the note of someone else" do
    note = create(:comment, subject: recipe, author: manager.user, body: "Moins de piment")
    give(kitchen_access: "1")

    patch comment_path(note), params: { comment: { body: "Piraté" } }, headers: stream
    expect(response).to have_http_status(:forbidden)
    delete comment_path(note), headers: stream
    expect(response).to have_http_status(:forbidden)
    expect(note.reload.body).to eq("Moins de piment")
  end

  it "lists in the opinions of the household a guest who rated, even once their period is over" do
    manager.user.update!(name: "Paul")
    guest.user.update!(name: "Camille")
    create(:recipe_rating, recipe:, user: guest.user, value: 2)
    give(kitchen_access: "1")

    get recipe_path(recipe, tab: "notes")
    expect(page.at_css("#recipe-notes").text.squish).to include("Paul", "Camille On adore")

    guest.update!(access_ends_on: Time.zone.today - 1)
    other = create(:household_member, household:, role: :guest, guest_kitchen_access: true)
    other.user.update!(name: "Inès")
    get recipe_path(recipe, tab: "notes")
    expect(response).to have_http_status(:not_found)
    expect(recipe.ratings.count).to eq(1)

    post session_path, params: { email: other.user.email, password: "passwordpassword" }
    get recipe_path(recipe, tab: "notes")
    expect(page.at_css("#recipe-notes").text).to include("Camille")
    expect(page.at_css("#recipe-notes").text).not_to include("Inès")
  end

  it "counts the recipes of the open kitchen on the Cuisine poster of the wall" do
    give(kitchen_access: "1")

    get root_path

    expect(page.at_css("[data-section=kitchen]").text).to include("1 recette")
  end
end
