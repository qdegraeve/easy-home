require "rails_helper"

# Sharing a recipe as text (ADR 0031, docs/conception/cuisine.md, § 8): from the Infos tab, for the chosen number of
# people, the plain text of the recipe is shown and can be copied. (Web Share and the Android menu are tested in
# spec/javascript: a headless browser has neither.)
RSpec.describe "Recipe sharing", type: :system do
  it "shows the text of the recipe for the chosen number of people and copies it" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword", name: "Camille")
    recipe = create(
      :recipe,
      household: user.households.sole,
      name: "Rougail saucisses",
      servings: 4,
      ingredients: "400 g de riz\n2 tomates",
      steps: "Faire dorer les saucisses.\nServir bien chaud."
    )
    create(:comment, subject: recipe, author: user, body: "Moins de piment")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Cuisine")

    click_on "Rougail saucisses"
    within("dialog#modal-dialog[open]") do
      click_on "Une personne de plus"
      expect(page).to have_content("5 personnes")
      click_on "Infos"

      expect(page).to have_css("pre", text: "Rougail saucisses (5 personnes)")
      expect(page).to have_css("pre", text: "- 500 g de riz")
      expect(page).to have_css("pre", text: "1. Faire dorer les saucisses.")
      expect(page).to have_css("pre", text: "- Camille : Moins de piment")

      click_on "Copier le texte"
      expect(page).to have_css("[role=status]", text: "Texte copié")
    end
  end
end
