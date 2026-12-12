require "rails_helper"

# Critical journey (docs/tests.md, ADR 0019): the neighbour during the holidays. Invited with one plant and the tasks
# of the house opened, for a period, they see and do those tasks only.
RSpec.describe "Guests", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household, name: "Maison") }
  let!(:manager) { create(:household_member, household:, role: :manager, user: create(:user, name: "Quentin")).user }

  around { |example| travel_to(Time.zone.parse("2026-12-20 09:00")) { example.run } }

  def sign_in_as(user)
    visit new_session_path
    fill_in "Ton adresse e-mail", with: user.email
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
  end

  it "opens a plant and the house tasks to a guest, who does them and sees nothing else" do
    create(:plant, :watered, household:, name: "Ficus", interval_days: 1, last_watered_at: 1.day.ago)
    create(:plant, :watered, household:, name: "Orchidée", interval_days: 1, last_watered_at: 1.day.ago)
    create(:equipment, household:, name: "Piscine")

    visit new_session_path
    fill_in "Ton adresse e-mail", with: manager.email
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Réglages")
    click_on "Membres du foyer"
    click_on "Inviter quelqu'un"
    fill_in "E-mail", with: "marc@example.com"
    fill_in "Prénom", with: "Marc"
    choose "Invité"
    check "Ficus"
    check "Tâches de la maison"
    fill_in "Du", with: "2026-12-20"
    fill_in "Au", with: "2027-01-05"
    click_on "Envoyer l'invitation"
    expect(page).to have_content("Invitation envoyée à marc@example.com.")
    link = URI(ActionMailer::Base.deliveries.last.text_part.body.to_s[%r{http\S+/invitations/\S+}]).path
    open_section("Réglages")
    click_on "Se déconnecter"
    within("dialog", text: "Se déconnecter ?") { click_on "Se déconnecter" }

    visit link
    expect(page).to have_content("Quentin t'invite comme invité.")
    fill_in "Prénom", with: "Marc"
    fill_in "Mot de passe", with: "passwordpassword"
    fill_in "Confirmation du mot de passe", with: "passwordpassword"
    click_on "Créer mon compte et rejoindre Maison"

    expect(page).to have_content("Bienvenue dans Maison.")
    open_section("Aujourd'hui")
    within("[aria-labelledby=due-today]") do
      expect(page).to have_content("Ficus")
      expect(page).to have_no_content("Orchidée")
    end

    open_section("Plantes")
    expect(page).to have_link("Ficus")
    expect(page).to have_no_link("Orchidée")
    click_link "Ficus"
    expect(page).to have_no_link("Modifier")
    expect(page).to have_no_link("Ajouter une tâche")

    travel_to(Time.zone.parse("2027-01-06 09:00"))
    open_section("Aujourd'hui")
    expect(page).to have_content("Ton accès à Maison s'est terminé le")
    expect(page).to have_no_content("Ficus")
  end

  # Critical journey (ADR 0024): the landlord sees everything, does nothing.
  it "makes a guest read only: they see the tasks without doing any" do
    create(:plant, :watered, household:, name: "Ficus", interval_days: 1, last_watered_at: 1.day.ago)
    landlord = create(:household_member, household:, role: :guest, user: create(:user, name: "Paul"))

    sign_in_as(manager)
    open_section("Réglages")
    click_on "Membres du foyer"
    click_on "Gérer Paul"
    expect(page).to have_content("Ce que cette personne peut faire")
    check "Tout ouvrir"
    choose "Lecture seule"
    click_on "Enregistrer les accès"
    expect(page).to have_content("Accès de Paul enregistrés.")
    expect(page).to have_content("Invité en lecture seule")
    open_section("Réglages")
    click_on "Se déconnecter"
    within("dialog", text: "Se déconnecter ?") { click_on "Se déconnecter" }

    sign_in_as(landlord.user)
    open_section("Aujourd'hui")
    within("[aria-labelledby=due-today]") do
      expect(page).to have_content("Ficus")
      expect(page).to have_no_button("J'ai arrosé : Ficus")
    end
    within("section[aria-labelledby=due-today]") { click_on "Ficus" }
    expect(page).to have_content("Arrosage")
    expect(page).to have_no_button("J'ai arrosé")
  end

  # Critical journey (ADR 0024): the neighbour who waters, given all the plants, sees one added afterwards.
  it "opens all the plants to a guest, who sees a plant added afterwards" do
    create(:plant, :watered, household:, name: "Ficus")
    create(:equipment, household:, name: "Piscine")
    neighbour = create(:household_member, household:, role: :guest, user: create(:user, name: "Marc"))

    sign_in_as(manager)
    open_section("Réglages")
    click_on "Membres du foyer"
    click_on "Gérer Marc"
    check "Toutes les plantes"
    click_on "Enregistrer les accès"
    expect(page).to have_content("Accès de Marc enregistrés.")
    open_section("Réglages")
    click_on "Se déconnecter"
    within("dialog", text: "Se déconnecter ?") { click_on "Se déconnecter" }
    create(:plant, :watered, household:, name: "Monstera")

    sign_in_as(neighbour.user)
    open_section("Plantes")
    expect(page).to have_link("Ficus")
    expect(page).to have_link("Monstera")
    open_section("Maison")
    expect(page).to have_no_content("Piscine")
  end
end
