require "rails_helper"

# Critical journey (docs/tests.md, ADR 0024, 0025): the admin invites a friend from the admin panel, who creates their
# account from the link, then their own household.
RSpec.describe "Sponsorships", type: :system do
  let!(:admin) { create(:user, :with_household, name: "Léa", email: "lea@example.com", admin: true) }

  it "sponsors someone who creates their account, then their own household" do
    visit new_session_path
    fill_in "Ton adresse e-mail", with: "lea@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Réglages")
    click_on "Administration"
    click_on "Inviter quelqu'un"
    fill_in "E-mail", with: "marc@example.com"
    click_on "Envoyer le lien"
    expect(page).to have_content("Lien pour créer son compte envoyé à marc@example.com.")
    expect(page).to have_content("marc@example.com")
    link = URI(ActionMailer::Base.deliveries.last.text_part.body.to_s[%r{http\S+/invitations/\S+}]).path

    # Opened by mistake while still signed in as Léa: signing out comes back to the link.
    visit link
    expect(page).to have_content("Ce lien est pour marc@example.com, pas pour ce compte.")
    click_on "Se déconnecter"
    expect(page).to have_content("Léa t'invite à utiliser Easy Home pour ta maison.")
    fill_in "Prénom", with: "Marc"
    fill_in "Mot de passe", with: "passwordpassword"
    fill_in "Confirmation du mot de passe", with: "passwordpassword"
    click_on "Créer mon compte"

    expect(page).to have_content("Bienvenue ! Crée ton foyer pour commencer.")
    fill_in "Nom du foyer", with: "Chez Marc"
    click_on "Créer le foyer"
    expect(page).to have_css("#wall")
    visit settings_path # the toast is over its poster for a moment
    click_on "Mes foyers"
    expect(page).to have_content("Chez Marc")
    expect(page).to have_no_content(admin.household_members.sole.household.name)
  end

  it "disables an account from the admin panel, which can no longer sign in" do
    marc = create(:user, :with_household, name: "Marc", email: "marc@example.com")

    visit new_session_path
    fill_in "Ton adresse e-mail", with: "lea@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Réglages")
    click_on "Administration"
    click_on marc.email
    accept_confirm { click_on "Désactiver" }
    expect(page).to have_content("Compte désactivé : il ne peut plus se connecter.")
    click_on "Retour à l'application"
    open_section("Réglages")
    click_on "Se déconnecter"
    within("dialog", text: "Se déconnecter ?") { click_on "Se déconnecter" }

    fill_in "Ton adresse e-mail", with: "marc@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_content("Ce compte est désactivé.")
  end
end
