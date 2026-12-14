require "rails_helper"

# Critical journey: the useful addresses (ADR 0029, "Adresses"): a restaurant added from the "+" of the wall and
# kept as a favorite, a doctor from the banner, the list grouped with its buttons, the sheet in the modal, then
# changed and deleted.
RSpec.describe "Contacts", type: :system do
  def sign_in_as_quentin
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
  end

  it "adds a favorite restaurant and a doctor, opens a sheet, then changes and deletes an address" do
    sign_in_as_quentin
    expect(page).to have_css("[data-section=addresses]", text: "Aucune adresse")

    open_add_menu
    click_on "Une adresse"
    fill_in "Nom", with: "Snack Lulu"
    choose "Restos", allow_label_click: true
    fill_in "Téléphone", with: "0262 12 34 56"
    fill_in "Adresse", with: "12 rue de l'Église, Saint-Denis"
    fill_in "Lien", with: "https://example.com/menu"
    fill_in "À savoir", with: "Fermé le lundi\nDemander Lulu"
    check "Favori"
    click_on "Ajouter l'adresse"

    expect(page).to have_content("Adresse « Snack Lulu » ajoutée.")
    within("section[aria-labelledby=contacts-favorites]") do
      expect(page).to have_content("Snack Lulu")
      expect(page).to have_content("Fermé le lundi")
      expect(page).to have_no_content("Demander Lulu")
      expect(page).to have_css("a[href='tel:0262123456']", text: "Appeler")
      expect(page).to have_css("a[href*='google.com/maps/search/?api=1&query=12%20rue']", text: "Y aller")
      expect(page).to have_css("a[href='https://example.com/menu'][target=_blank]", text: "Menu")
    end

    click_on "Ajouter une adresse"
    fill_in "Nom", with: "Dr Payet"
    choose "Santé", allow_label_click: true
    fill_in "Téléphone", with: "0262 65 43 21"
    fill_in "À savoir", with: "Médecin généraliste"
    click_on "Ajouter l'adresse"
    expect(page).to have_content("Adresse « Dr Payet » ajoutée.")
    within("section[aria-labelledby=contacts-health]") do
      expect(page).to have_content("Dr Payet")
      expect(page).to have_link("Appeler")
      expect(page).to have_no_link("Y aller")
      expect(page).to have_no_link("Menu")
    end

    open_wall
    expect(page).to have_css("[data-section=addresses]", text: "2 adresses")
    open_section("Adresses")

    # The search filters the rows in place: no request, accents and case aside.
    fill_in "Chercher une adresse", with: "MEDECIN"
    expect(page).to have_css("section[aria-labelledby=contacts-health]", text: "Dr Payet")
    expect(page).to have_no_css("section[aria-labelledby=contacts-favorites]")
    expect(page).to have_no_content("Snack Lulu")
    fill_in "Chercher une adresse", with: "tondeuse"
    expect(page).to have_content("Aucune adresse ne correspond.")
    expect(page).to have_no_css("section")
    fill_in "Chercher une adresse", with: ""
    expect(page).to have_content("Snack Lulu")
    expect(page).to have_no_content("Aucune adresse ne correspond.")

    # The sheet opens over the list, which stays where it is.
    find("a[href='#{contact_path(Contact.find_by!(name: 'Snack Lulu'))}']").click
    within("dialog#modal-dialog[open]") do
      expect(page).to have_css("h1", text: "Snack Lulu")
      expect(page).to have_content("0262 12 34 56")
      expect(page).to have_content("12 rue de l'Église, Saint-Denis")
      expect(page).to have_content("Demander Lulu")
      expect(page).to have_button("Copier le numéro de Snack Lulu")
      click_on "Modifier « Snack Lulu »"
    end
    expect(page).to have_current_path(/\/adresses\/\d+\/edit/)
    fill_in "Nom", with: "Chez Lulu"
    click_on "Enregistrer"
    expect(page).to have_content("Adresse « Chez Lulu » enregistrée.")

    # The star of the sheet: one tap, the sheet stays open, the list is refreshed once it is closed, the search kept.
    fill_in "Chercher une adresse", with: "payet"
    expect(page).to have_no_css("a[href='#{contact_path(Contact.find_by!(name: 'Chez Lulu'))}']")
    find("a[href='#{contact_path(Contact.find_by!(name: 'Dr Payet'))}']").click
    within("dialog#modal-dialog[open]") { click_on "Ajouter « Dr Payet » aux favoris" }
    expect(page).to have_css("dialog#modal-dialog[open]")
    expect(page).to have_button("Retirer « Dr Payet » des favoris")
    within("dialog#modal-dialog[open]") { click_on "Fermer" }
    expect(page).to have_css("section[aria-labelledby=contacts-favorites]", text: "Dr Payet")
    expect(page).to have_no_css("section[aria-labelledby=contacts-health]")
    expect(page).to have_field("Chercher une adresse", with: "payet")
    expect(page).to have_no_css("a[href='#{contact_path(Contact.find_by!(name: 'Chez Lulu'))}']")
    fill_in "Chercher une adresse", with: ""

    find("a[href='#{contact_path(Contact.find_by!(name: 'Chez Lulu'))}']").click
    within("dialog#modal-dialog[open]") { click_on "Modifier « Chez Lulu »" }
    click_on "Supprimer l'adresse"
    within("dialog") { click_on "Supprimer l'adresse" }
    expect(page).to have_content("Adresse « Chez Lulu » supprimée.")
    expect(page).to have_css("section[aria-labelledby=contacts-favorites]", text: "Dr Payet")
  end
end
