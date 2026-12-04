require "rails_helper"

# Critical journey: the shopping list (docs/conception/liste-de-courses.md). Filling it must be immediate: a name,
# Enter, and the next one at once, the field empty and still focused (the keyboard stays open on a phone).
RSpec.describe "Shopping list", type: :system do
  def field
    find_field("Ajouter un article…")
  end

  it "adds articles in a row, checks them, changes one, clears the basket and brings it back" do
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    go_to_tab("Courses")
    expect(page).to have_css("h1", text: "Courses")
    expect(page).to have_content("Rien à acheter")

    field.send_keys("lait", :enter)
    field.send_keys("3 avocats", :enter)
    field.send_keys("café", :enter)
    expect(page).to have_css("li", text: "Café")
    expect(page.all("main li").map(&:text)).to eq([ "Lait\nModifier", "Avocats · 3\nModifier", "Café\nModifier" ])
    expect(field.value).to eq("")
    expect(page.evaluate_script("document.activeElement.name")).to eq("shopping_item[name]")

    click_on "Cocher « Lait »"
    expect(page).to have_content("Dans le panier · 1")
    expect(page).to have_button("Décocher « Lait »")

    click_on "Modifier « Avocats »"
    fill_in "Quantité", with: "4"
    click_on "Enregistrer"
    expect(page).to have_content("« Avocats » enregistré.")
    expect(page).to have_css("li", text: "Avocats · 4")

    click_on "Vider les cochés"
    expect(page).to have_content("1 article retiré de la liste.")
    expect(page).to have_no_content("Dans le panier")
    within("#toasts") { click_on "Annuler" }
    expect(page).to have_content("1 article remis dans le panier.")
    expect(page).to have_button("Décocher « Lait »")

    click_on "Modifier « Café »"
    click_on "Retirer de la liste"
    expect(page).to have_content("« Café » retiré de la liste.")
    expect(page).to have_no_css("li", text: "Café")
  end
end
