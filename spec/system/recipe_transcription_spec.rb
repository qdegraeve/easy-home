require "rails_helper"

# Critical journey: a new recipe from a pasted text or a link (docs/conception/cuisine.md, § 7). "Nouvelle recette" has
# the original text on the left and the recipe on the right (two tabs on a phone, which opens the recipe by itself after
# "Transcrire"). The text is cut into the fields by rules, the name is missing and asked, nothing is saved until
# "Ajouter la recette", and the sheet then shows "À savoir". A link is read (a fake fetcher: no network); a second
# transcription over a filled recipe asks first.
RSpec.describe "Recipe transcription", type: :system do
  after { page.current_window.resize_to(390, 844) }

  let(:pasted) do
    <<~TEXT
      Compte environ une heure en tout, dont la moitié au four.

      Ingrédients (plat de 25 cm)

      | Ingrédient | Quantité |
      |---|---|
      | Chouchous | 3 |
      | Gruyère | 200 g |
      1 sachet de levure et 1 c. à café de cannelle

      Étapes

      1. Coupe les chouchous en fines rondelles.
      2. Enfourne 30 min à 200 °C.

      Conservation : 3 jours au frigo.
    TEXT
  end

  def sign_in_as_quentin
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword", name: "Camille")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
  end

  def open_new_recipe
    open_add_menu
    click_on "Une recette"
    expect(page).to have_css("h1", text: "Nouvelle recette")
  end

  def serve_fixture(name, address)
    RecipeImport.fetcher.serve(address, Rails.root.join("spec/fixtures/recipe_import/#{name}.html").read)
  end

  it "transcribes a pasted text on a phone, asks the name, saves, and shows what is good to know" do
    sign_in_as_quentin
    open_new_recipe

    expect(page).to have_css("[role=tab][aria-selected=true]", text: "Texte d'origine")
    expect(page).to have_no_field("Nom")
    fill_in "Texte d'origine", with: pasted
    click_on "Transcrire"

    expect(page).to have_css("[role=tab][aria-selected=true]", text: "Recette")
    expect(page).to have_css(
      "[role=status]",
      text: "Transcrite : 3 ingrédients, 2 étapes, 3 infos dans À savoir. Vérifie, puis ajoute la recette."
    )
    expect(page).to have_content("Le texte ne donne pas de nom : écris-le.")
    expect(page).to have_content("Une ligne semble contenir deux ingrédients")
    expect(page).to have_field(
      "Ingrédients",
      with: "3 chouchous\n200 g gruyère\n1 sachet de levure et 1 c. à café de cannelle"
    )
    expect(page).to have_field("Étapes", with: "Coupe les chouchous en fines rondelles.\nEnfourne 30 min à 200 °C.")
    expect(page).to have_field(
      "À savoir",
      with: /\ACompte environ une heure.*\n\nPlat de 25 cm\n\nConservation : 3 jours au frigo\.\z/
    )
    expect(Recipe.count).to eq(0)

    click_on "Texte d'origine"
    expect(page).to have_field("Texte d'origine", with: pasted)
    click_on "Recette"

    fill_in "Nom", with: "Gratin de chouchou"
    click_on "Ajouter la recette"

    expect(page).to have_content("Recette « Gratin de chouchou » ajoutée.")
    click_on "Gratin de chouchou"
    within("dialog#modal-dialog[open]") do
      click_on "Infos"
      expect(page).to have_css("h2", text: "À savoir")
      expect(page).to have_content("Conservation : 3 jours au frigo.")
    end
    expect(Recipe.sole.good_to_know).to include("Plat de 25 cm")
  end

  it "writes a recipe directly from the link of the phone" do
    sign_in_as_quentin
    open_new_recipe

    click_on "écris-la directement"
    expect(page).to have_css("[role=tab][aria-selected=true]", text: "Recette")
    fill_in "Nom", with: "Salade"
    fill_in "Ingrédients", with: "1 salade"
    click_on "Ajouter la recette"

    expect(page).to have_content("Recette « Salade » ajoutée.")
  end

  it "reads a link next to its text on a computer, tells a failure, and asks before replacing a filled recipe" do
    link = "https://recettes.example.com/rougail"
    serve_fixture("graph", link)
    serve_fixture("no_recipe", "https://blog.example.com/vacances")
    sign_in_as_quentin
    page.current_window.resize_to(1280, 900)
    open_new_recipe

    expect(page).to have_no_css("[role=tab]")
    expect(page).to have_field("Nom")

    fill_in "Texte d'origine", with: "https://blog.example.com/vacances"
    click_on "Transcrire"
    expect(page).to have_css("[role=alert]", text: "Ce site ne décrit pas sa recette. Copie-la à la main.")
    expect(page).to have_field("Texte d'origine", with: "https://blog.example.com/vacances")

    fill_in "Texte d'origine", with: link
    click_on "Transcrire"
    expect(page).to have_css("[role=status]", text: "Lue sur le site : 4 ingrédients, 2 étapes.")
    expect(page).to have_field("Nom", with: "Rougail saucisses")
    expect(page).to have_field("Pour", with: "6")
    expect(page).to have_field("Source", with: "recettes.example.com")
    expect(page).to have_no_css("[role=alert]", text: "Ce site ne décrit pas")
    expect(page).to have_field("Texte d'origine", with: link)

    fill_in "Texte d'origine", with: "Tarte aux pommes pour 8\n\nIngrédients\n6 pommes\n\nÉtapes\nCuis la tarte 40 min."
    click_on "Transcrire"
    within("dialog#confirm-dialog[open]") do
      expect(page).to have_content("Remplacer la recette ?")
      expect(page).to have_content("Ce que tu as rempli sera remplacé par la nouvelle transcription.")
      click_on "Revenir"
    end
    expect(page).to have_field("Nom", with: "Rougail saucisses")

    click_on "Transcrire"
    within("dialog#confirm-dialog[open]") { click_on "Remplacer" }
    expect(page).to have_field("Nom", with: "Tarte aux pommes")
    expect(page).to have_field("Pour", with: "8")
    expect(page).to have_field("Source", with: "")
    expect(Recipe.count).to eq(0)

    click_on "Ajouter la recette"
    expect(page).to have_content("Recette « Tarte aux pommes » ajoutée.")
    expect(Recipe.sole).to have_attributes(servings: 8, steps: "Cuis la tarte 40 min.")
  end
end
