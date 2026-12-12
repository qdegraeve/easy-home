require "rails_helper"

# Critical journey: an article unchecked in the basket goes back to its store, under its aisle, on a phone and on a
# computer; the other articles stay in the basket.
RSpec.describe "Unchecking in the basket", type: :system do
  after { page.current_window.resize_to(390, 844) }

  def sign_in
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Courses")
  end

  [ [ 390, 844, true ], [ 1280, 900, false ] ].each do |width, height, phone|
    it "puts it back in its store at #{width} px" do
      household = create(:user, :with_household, email: "quentin@example.com").households.sole
      leclerc = create(:store, household:, name: "Leclerc")
      create(:shopping_item, :checked, household:, name: "Pâtes", store: leclerc, aisle: "Épicerie")
      create(:shopping_item, :checked, household:, name: "Lait", store: leclerc, aisle: "Frais")
      create(:shopping_item, household:, name: "Riz", store: leclerc, aisle: "Boulangerie")
      page.current_window.resize_to(width, height)
      sign_in

      click_on "Panier : 2 articles" if phone
      within("#basket") { click_on "Remettre « Pâtes » dans la liste" }

      # Only true once the list came back from the server: the article is in its store, in the list of its aisle.
      within("section[aria-labelledby=store-#{leclerc.id}]") do
        expect(page).to have_xpath(
          ".//h3[normalize-space()='Épicerie']/following-sibling::ul[1]//button[@aria-label='Cocher « Pâtes »']"
        )
      end
      within("#basket") do
        expect(page).to have_no_content("Pâtes")
        expect(page).to have_button("Remettre « Lait » dans la liste")
        expect(page).to have_no_css("button[aria-label='Décocher « Lait »']") # no circle in the basket
      end
      expect(page).to have_button("Panier : 1 article") if phone
    end
  end
end
