require "rails_helper"

# "Partager" in the Infos tab of a recipe (ADR 0031, docs/conception/cuisine.md, § 8): the plain text of the recipe, for
# the number of people chosen, with the notes of the household. Same rights as the sheet.
RSpec.describe "Recipe share text", type: :request do
  let(:user) { create(:user, :with_household, name: "Camille Dupont") }
  let(:household) { user.households.sole }
  let(:recipe) do
    create(
      :recipe,
      household:,
      name: "Rougail <saucisses>",
      servings: 4,
      ingredients: "400 g de riz\n2 tomates",
      steps: "Faire dorer.\nServir chaud.",
      source: "La recette de mamie",
      source_url: "https://example.com/rougail"
    )
  end

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def share_box
    response.parsed_body.at_css("pre[data-share-target=text]")
  end

  it "adds what is good to know after the steps" do
    recipe.update!(good_to_know: "Se garde 3 jours.")
    sign_in

    get recipe_path(recipe, tab: "infos")

    expect(share_box.text).to include("2. Servir chaud.\n\nÀ savoir\nSe garde 3 jours.")
  end

  it "shows the text of the recipe, escaped, with the first name of the authors of the notes" do
    create(:comment, subject: recipe, author: user, body: "Moins de piment")
    create(:comment, subject: recipe, author: nil, body: "Très bon")
    sign_in

    get recipe_path(recipe, tab: "infos")

    expect(response.body).to include("Rougail &lt;saucisses&gt; (4 personnes)")
    expect(share_box.text).to eq(
      <<~TEXT.chomp
        Rougail <saucisses> (4 personnes)

        Ingrédients
        - 400 g de riz
        - 2 tomates

        Préparation
        1. Faire dorer.
        2. Servir chaud.

        Notes
        - Un ancien membre : Très bon
        - Camille : Moins de piment

        Source : La recette de mamie
        https://example.com/rougail
      TEXT
    )
    buttons = response.parsed_body.css("[data-controller~=share] button").map { |button| button.text.squish }
    expect(buttons).to eq([ "Partager", "Copier le texte" ])
  end

  it "scales the ingredients for the servings of the address" do
    sign_in

    get recipe_path(recipe, tab: "infos", servings: 8)

    expect(share_box.text).to include("(8 personnes)", "- 800 g de riz", "- 4 tomates", "1. Faire dorer.")
  end

  it "is not on the other tabs" do
    sign_in

    get recipe_path(recipe, tab: "steps")

    expect(response.parsed_body.at_css("[data-controller~=share]")).to be_nil
  end

  it "gives nothing for the recipe of another household nor to a guest" do
    other = create(:recipe)
    sign_in
    get recipe_path(other, tab: "infos")
    expect(response).to have_http_status(:not_found)

    sign_in(create(:household_member, household:, role: :guest, guest_full_access: true).user)
    get recipe_path(recipe, tab: "infos")
    expect(response).to have_http_status(:not_found)
  end
end
