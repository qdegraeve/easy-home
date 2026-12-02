require "rails_helper"

# Critical journey: the practical information of the house (UX review v3, "Infos pratiques"): the Wi-Fi added from the
# "+" of Maison, its password masked, shown on demand; then changed and deleted.
RSpec.describe "Practical information", type: :system do
  it "adds the Wi-Fi from Maison, shows its masked password, then changes and deletes it" do
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_house
    click_on "Ajouter"
    click_on "Une info pratique"
    click_on "Wi-Fi"
    fill_in "Réseau", with: "Maison-Test"
    fill_in "Mot de passe", with: "correct-horse"
    check "Sensible"
    click_on "Ajouter l'info"

    expect(page).to have_content("Info « Wi-Fi » ajoutée.")
    within("section[aria-labelledby=infos-internet]") do
      expect(page).to have_content("Réseau · Maison-Test")
      expect(page).to have_no_content("correct-horse")
      click_on "Afficher : Wi-Fi"
      expect(page).to have_content("correct-horse")
      click_on "Masquer"
      expect(page).to have_no_content("correct-horse")
      click_on "Modifier « Wi-Fi »"
    end
    fill_in "Mot de passe", with: "battery-staple"
    click_on "Enregistrer"
    expect(page).to have_content("Info « Wi-Fi » enregistrée.")

    click_on "Modifier « Wi-Fi »"
    click_on "Supprimer l'info"
    within("dialog") { click_on "Supprimer l'info" }
    expect(page).to have_content("Info « Wi-Fi » supprimée.")
    expect(page).to have_content("Aucune info pour l'instant")
  end
end
