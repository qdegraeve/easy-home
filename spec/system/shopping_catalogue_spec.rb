require "rails_helper"

# Critical journey: the catalogue of the household (docs/conception/liste-de-courses.md, § 2 and 7). An article bought
# once at Leclerc is proposed from its first letters, without a request per letter, and goes back there by itself.
RSpec.describe "Shopping list catalogue", type: :system do
  it "proposes an article already bought, and puts it back in its store by itself" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    create(:store, household: user.households.sole, name: "Leclerc")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Courses")
    expect(page).to have_css("h1", text: "Courses")

    click_on "Leclerc"
    find_field("Ajouter chez Leclerc…").send_keys("lardons", :enter)
    click_on "Cocher « Lardons »"
    click_on "Panier : 1 article"
    click_on "Vider le panier"
    expect(page).to have_content("1 article retiré de la liste.")

    click_on "Tout"
    expect(page).to have_css("nav[aria-label=Magasins] a[aria-current=true]", text: "Tout")
    field = find_field("Ajouter un article…")
    field.send_keys("LA")
    within("[role=listbox]") { find("[role=option]", text: "Lardons").click }
    expect(page).to have_css("section[aria-labelledby^=store] h2", text: "Leclerc")
    within(find("section[aria-labelledby^=store]", text: "Leclerc")) do
      expect(page).to have_css("li", text: "Lardons")
    end
    expect(page).to have_no_css("[role=listbox]")
    expect(field.value).to eq("")
  end
end
