require "rails_helper"

# Critical journey: the recipes of the household (ADR 0031, "Cuisine"): one added from the "+" of the wall, found in
# the list, its sheet opened in the modal (ingredients, numbered steps with a timer pill, facts), then changed and
# deleted after a confirmation that says the notes go too.
RSpec.describe "Recipes", type: :system do
  def sign_in_as_quentin
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword", name: "Camille")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
  end

  it "adds a recipe, finds it, reads its sheet, changes it and deletes it" do
    sign_in_as_quentin
    expect(page).to have_css("[data-section=kitchen]", text: "Aucune recette")

    open_add_menu
    click_on "Une recette"
    fill_in "Nom", with: "Rougail saucisses"
    choose "Plat", allow_label_click: true
    choose "Moyen", allow_label_click: true
    fill_in "Préparation (minutes)", with: "15"
    fill_in "Cuisson (minutes)", with: "40"
    fill_in "Pour combien de personnes", with: "6"
    fill_in "Ingrédients", with: "6 saucisses\n2 tomates\nsel, poivre"
    fill_in "Étapes", with: "Faire dorer les saucisses.\nLaisse mijoter 20 min.\nServir bien chaud."
    fill_in "Source", with: "La recette de mamie"
    fill_in "Lien de la source", with: "https://example.com/rougail"
    click_on "Ajouter la recette"

    expect(page).to have_content("Recette « Rougail saucisses » ajoutée.")
    expect(page).to have_link("Rougail saucisses", text: "55 min, moyen")

    open_wall
    expect(page).to have_css("[data-section=kitchen]", text: "1 recette")
    open_section("Cuisine")

    click_on "Rougail saucisses"
    within("dialog#modal-dialog[open]") do
      expect(page).to have_css("h1", text: "Rougail saucisses")
      expect(page).to have_content("Plat, de Camille")
      expect(page).to have_content("55 min, moyen")
      expect(page).to have_css("li", text: "6 saucisses")
      expect(page).to have_css("li", text: "sel, poivre")

      click_on "Étapes"
      expect(page).to have_css("ol li", count: 3)
      expect(page).to have_css("ol li", text: "Laisse mijoter 20 min.")
      expect(page).to have_content("Minuteur : 20 min")

      click_on "Infos"
      expect(page).to have_css("dl > div", text: "Pour combien de personnes\n6 personnes")
      expect(page).to have_content("La recette de mamie")
      expect(page).to have_css("a[href='https://example.com/rougail'][target=_blank][rel='noopener noreferrer']")

      click_on "Modifier « Rougail saucisses »"
    end

    expect(page).to have_current_path(/\/recettes\/\d+\/edit/)
    fill_in "Nom", with: "Rougail saucisses de mamie"
    click_on "Enregistrer"
    expect(page).to have_content("Recette « Rougail saucisses de mamie » enregistrée.")

    click_on "Rougail saucisses de mamie"
    within("dialog#modal-dialog[open]") { click_on "Modifier « Rougail saucisses de mamie »" }
    click_on "Supprimer la recette"
    within("dialog") do
      expect(page).to have_content("Ses notes et les avis du foyer disparaissent aussi.")
      click_on "Supprimer la recette"
    end

    expect(page).to have_content("Recette « Rougail saucisses de mamie » supprimée.")
    expect(page).to have_content("Aucune recette pour l'instant")
  end
end
