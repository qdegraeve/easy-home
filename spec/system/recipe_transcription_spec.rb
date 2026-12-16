require "rails_helper"

# Critical journey: a recipe imported from a link (docs/conception/cuisine.md, § 7). From the "+" of the wall, "Nouvelle
# recette" offers two ways; "Depuis un lien" reads the page (a fake fetcher: no network) and opens the form of a recipe
# filled with what it describes, the source included; nothing is saved until the button, and the recipe then is in the
# list. A site that does not describe its recipe says so.
RSpec.describe "Recipe import", type: :system do
  def sign_in_as_quentin
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword", name: "Camille")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
  end

  def serve_fixture(name, address)
    RecipeImport.fetcher.serve(address, Rails.root.join("spec/fixtures/recipe_import/#{name}.html").read)
  end

  before { Recipes::ImportsController::RATE_LIMIT_STORE.clear }

  it "imports a recipe from a link, reads it over, saves it, and tells a site without recipe" do
    link = "https://recettes.example.com/rougail"
    serve_fixture("graph", link)
    serve_fixture("no_recipe", "https://blog.example.com/vacances")
    sign_in_as_quentin

    open_add_menu
    click_on "Une recette"
    expect(page).to have_css("h1", text: "Nouvelle recette")
    expect(page).to have_link("L'écrire ou la coller")
    click_on "Depuis un lien"

    fill_in "Adresse de la recette", with: "https://blog.example.com/vacances"
    click_on "Lire la recette"
    expect(page).to have_css("[role=alert]", text: "Ce site ne décrit pas sa recette. Copie-la à la main.")
    expect(page).to have_field("Adresse de la recette", with: "https://blog.example.com/vacances")

    fill_in "Adresse de la recette", with: link
    click_on "Lire la recette"

    expect(page).to have_content("Relis, corrige, puis enregistre")
    expect(page).to have_field("Nom", with: "Rougail saucisses")
    expect(page).to have_checked_field("Plat", visible: :all)
    expect(page).to have_field("Préparation (minutes)", with: "15")
    expect(page).to have_field("Cuisson (minutes)", with: "65")
    expect(page).to have_field("Pour combien de personnes", with: "6")
    expect(page).to have_field("Ingrédients", with: "6 saucisses fumées\n2 tomates\n1 oignon\nsel, poivre")
    expect(page).to have_field("Étapes", with: /Fais dorer les saucisses\.\nAjoute les tomates/)
    expect(page).to have_field("Source", with: "recettes.example.com")
    expect(page).to have_field("Lien de la source", with: link)
    expect(Recipe.count).to eq(0)

    fill_in "Nom", with: "Rougail saucisses de la maison"
    click_on "Ajouter la recette"

    expect(page).to have_content("Recette « Rougail saucisses de la maison » ajoutée.")
    expect(page).to have_link("Rougail saucisses de la maison", text: "1 h 20, facile")
    expect(Recipe.sole).to have_attributes(source: "recettes.example.com", source_url: link, servings: 6)
  end
end
