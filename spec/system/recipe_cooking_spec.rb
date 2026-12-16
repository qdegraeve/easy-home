require "rails_helper"

# Critical journey: cooking a recipe step by step (ADR 0031, docs/conception/cuisine.md, § 6): from the sheet, for the
# chosen number of people, a full-screen page with one step at a time, the ingredients to tick in a drawer (a phone),
# a timer that runs and is cancelled, then "Terminé" notes the recipe cooked today and goes back to the list.
RSpec.describe "Recipe cooking mode", type: :system do
  it "cooks a recipe step by step until Terminé" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword", name: "Camille")
    create(
      :recipe,
      household: user.households.sole,
      name: "Rougail saucisses",
      servings: 4,
      ingredients: "400 g de riz\n2 tomates",
      steps: "Faire dorer les saucisses.\nLaisse mijoter 20 min.\nServir bien chaud."
    )
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Cuisine")

    click_on "Rougail saucisses"
    within("dialog#modal-dialog[open]") do
      click_on "Une personne de plus"
      expect(page).to have_content("5 personnes")
      click_on "Cuisiner"
    end

    expect(page).to have_css("[data-cooking-target=step] h2", text: "Étape 1 sur 3")
    expect(page).to have_css("[data-cooking-target=step] p", text: "Faire dorer les saucisses.")
    expect(page).to have_content("Ensuite : Laisse mijoter 20 min.")
    expect(page).to have_no_css("nav[data-rail]")
    expect(page).to have_button("Précédente", disabled: true)
    expect(page).to have_no_button("Terminé")
    # The three buttons of a phone fit in its width (the browser of the suite is 390 px wide).
    overflowing = page.evaluate_script(<<~JS)
      [...document.querySelectorAll("nav button")]
        .filter((button) => button.scrollWidth > button.clientWidth || button.getBoundingClientRect().right > innerWidth)
        .map((button) => button.textContent.trim())
    JS
    expect(overflowing).to eq([])

    click_on "Ingrédients"
    within("aside") do
      expect(page).to have_content("Ingrédients pour 5 personnes")
      expect(page).to have_css("li", text: "500 g de riz")
      check("500 g de riz")
      expect(page).to have_checked_field("500 g de riz")
      click_on "Fermer"
    end
    expect(page).to have_no_css("aside", visible: :visible)

    click_on "Suivante"
    expect(page).to have_css("[data-cooking-target=step] h2", text: "Étape 2 sur 3")
    expect(page).to have_css("[data-cooking-target=step] p", text: "Laisse mijoter 20 min.")
    expect(page).to have_no_css("[data-cooking-target=step] p", text: "Faire dorer les saucisses.")
    click_on "Lancer le minuteur : 20 min"
    expect(page).to have_css("[role=timer]", text: /Étape 2 · 20 min\s*·\s*19:\d\d/)
    click_on "Annuler le minuteur"
    expect(page).to have_no_css("[role=timer]")

    click_on "Précédente"
    expect(page).to have_css("[data-cooking-target=step] p", text: "Faire dorer les saucisses.")
    click_on "Suivante"
    click_on "Suivante"
    expect(page).to have_css("[data-cooking-target=step] h2", text: "Étape 3 sur 3")
    expect(page).to have_no_button("Suivante")
    expect(page).to have_no_content("Ensuite")

    click_on "Terminé"

    expect(page).to have_content("Bravo ! « Rougail saucisses » est notée : faite aujourd'hui.")
    expect(page).to have_css("h1", text: "Cuisine")
    click_on "Rougail saucisses"
    expect(page).to have_css("#recipe-cooked-line", text: "Faite le #{I18n.l(Time.zone.today, format: :day_month)}")
  end
end
