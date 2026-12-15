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

  # Critical journey (docs/conception/cuisine.md, §§ 4 and 5): the portions of a recipe, the quantities recomputed, the
  # ingredients that miss sent to the shopping list (one already there stays as it is), then taken back.
  it "changes the portions, sends the missing ingredients to the shopping list and takes them back" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    household = user.households.sole
    create(
      :recipe,
      household:,
      name: "Riz cantonais",
      servings: 4,
      ingredients: "400 g de riz\n2 c. à soupe d'huile\n4 gousses d'ail\n1/4 citron\nsel, poivre"
    )
    create(:shopping_item, household:, name: "Riz", quantity: "1 kg")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Cuisine")

    click_on "Riz cantonais"
    within("dialog#modal-dialog[open]") do
      expect(page).to have_css("strong", text: "4 personnes")
      expect(page).to have_css("li", text: "400 g de riz déjà dans les courses")
      expect(page).to have_button("Ajouter aux courses", disabled: true)

      click_on "Une personne de plus"
      click_on "Une personne de plus"
      expect(page).to have_css("strong", text: "6 personnes")
      expect(page).to have_css("li", text: "600 g de riz")
      expect(page).to have_css("li", text: "3 c. à soupe d'huile")
      expect(page).to have_css("li", text: "6 gousses d'ail")
      expect(page).to have_css("li", text: "0,5 citron arrondi")
      expect(page).to have_css("li", text: "sel, poivre")

      # The number of people is kept from one tab to another.
      click_on "Étapes"
      click_on "Ingrédients"
      expect(page).to have_css("strong", text: "6 personnes")

      check "6 gousses d'ail"
      expect(page).to have_button("Ajouter 1 manquant aux courses")
      check "3 c. à soupe d'huile"
      check "600 g de riz"
      check "sel, poivre"
      click_on "Ajouter 4 manquants aux courses"

      # The panel stays open, with the message and its "Annuler", the boxes cleared, the badges up to date.
      expect(page).to have_css("[role=status]", text: "3 ingrédients dans les courses. Déjà dans les courses : riz.")
      expect(page).to have_css("strong", text: "6 personnes")
      expect(page).to have_css("li", text: "6 gousses d'ail déjà dans les courses")
      expect(page).to have_no_css("input[type=checkbox]:checked")
      expect(page).to have_button("Ajouter aux courses", disabled: true)

      click_on "Tout ajouter"
      expect(page).to have_css(
        "[role=status]",
        text: "1 ingrédient dans les courses. Déjà dans les courses : riz, huile, ail, sel, poivre."
      )
      expect(page).to have_css("li", text: "0,5 citron arrondi déjà dans les courses")
      click_on "Annuler"
      expect(page).to have_css("[role=status]", text: "1 ingrédient retiré des courses.")
      expect(page).to have_no_css("li", text: "citron arrondi déjà dans les courses")
      expect(page).to have_css("strong", text: "6 personnes")
      click_on "Fermer"
    end

    open_section("Courses")
    expect(page).to have_field("Quantité de « Ail »", with: "6 gousses")
    expect(page).to have_field("Quantité de « Huile »", with: "3 c. à soupe")
    expect(page).to have_content("Sel, poivre")
    expect(page).to have_field("Quantité de « Riz »", with: "1 kg")
    expect(page).to have_no_content("Citron")
  end
end
