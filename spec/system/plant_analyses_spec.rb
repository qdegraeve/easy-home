require "rails_helper"

# Critical journey: AI analysis of a plant (see docs/tests.md). The analyzer is the fake one (no call to Claude).
RSpec.describe "Plant analyses", type: :system do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  # The browser runs in its own directory: it needs absolute paths.
  def picture(name)
    file_fixture(name).expand_path.to_s
  end

  it "analyses the first photo automatically, then a chosen set of photos with a note" do
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"

    click_on "Ajouter"
    click_on "Une plante"
    fill_in "Nom", with: "Citronnier"
    fill_in "Arrosage", with: "3"
    attach_file "Photo", picture("plant_with_gps.jpg")
    click_on "Ajouter la plante"
    expect(page).to have_content("Analyse en cours")
    expect(page).to have_no_link("Nouvelle analyse")

    perform_enqueued_jobs
    refresh
    # Summed up on the plant page, in full in the panel over it.
    expect(page).to have_content("À surveiller")
    expect(page).to have_content("3 propositions à valider")
    click_on "Voir l'analyse"
    within("dialog#modal-dialog[open]") do
      expect(page).to have_css("h1", text: "Analyse de « Citronnier »")
      expect(page).to have_content("Citrus limon (Citronnier) · identification sûre")
      expect(page).to have_content("Pailler le pied · dans 3 j")
    end
    expect(page).to have_css("h1", text: "Citronnier") # the sheet stays behind
    close_dialog

    open_plant_tab("Photos")
    attach_file "Nouvelle photo", picture("plant.png") # sent once chosen
    expect(page).to have_content("Photo ajoutée.")

    @fake_plant_analyzer.answer = FakePlantAnalyzer::ANSWER.merge("health" => "ok", "actions" => [])
    open_plant_tab("Soins")
    click_on "Nouvelle analyse"
    check "Analyser la photo du mar 10 nov.", allow_label_click: true # the photo is the target
    # Photos taken on the spot, previewed in the grid; one taken back.
    attach_file "Nouvelle photo", picture("plant_wide.webp")
    attach_file "Nouvelle photo", picture("plant.png")
    expect(page).to have_css(%(img[alt="Photo prise à l'instant"]), count: 2)
    first(:button, "Retirer cette photo").click
    expect(page).to have_css(%(img[alt="Photo prise à l'instant"]), count: 1)
    fill_in "Une question, une remarque ? (facultatif)", with: "Est-ce que ça va mieux ?"
    click_on "Lancer l'analyse"
    # Followed in the panel, which stays open while the page refreshes itself with the result.
    within("dialog#modal-dialog[open]") do
      expect(page).to have_content("Analyse lancée")
      expect(page).to have_content("Ta remarque : Est-ce que ça va mieux ?")
    end
    perform_enqueued_jobs
    within("dialog#modal-dialog[open]") { expect(page).to have_content("En forme") }
    expect(page).to have_css("img[alt='Photo analysée du mar 10 nov.']")
    expect(page).to have_css("img[alt='Photo analysée du lun 16 nov.']")
    expect(@fake_plant_analyzer.calls.last[:images].size).to eq(3)
    expect(@fake_plant_analyzer.calls.last[:text]).to include("Note from the owner: Est-ce que ça va mieux ?")

    # Every analysis stays in the history of the plant.
    close_dialog
    open_plant_tab("Historique")
    within("section[aria-labelledby=analyses]") do
      expect(page).to have_link(count: 2)
      all("a").last.click
    end
    within("dialog#modal-dialog[open]") { expect(page).to have_content("À surveiller") }
  end

  it "shows a failed analysis, then restarts it with the same photos and note" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    plant = create(:plant, :watered, household: user.households.first, name: "Citronnier")
    older = create(:photo, plant:, taken_at: Time.zone.parse("2026-11-02 09:00"))
    create(:photo, plant:, taken_at: Time.zone.parse("2026-11-12 09:00"))
    @fake_plant_analyzer.error = "claude failed: Failed to authenticate"

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_plant("Citronnier")
    click_on "Nouvelle analyse"
    uncheck "Analyser la photo du jeu 12 nov.", allow_label_click: true # the photo is the target
    check "Analyser la photo du lun 2 nov.", allow_label_click: true # the photo is the target
    # A check shows on the chosen photo only (no transition on the icon: the computed style is immediate).
    shown = ->(date) { evaluate_script(<<~JS) }
      getComputedStyle(document.getElementById("photo_#{plant.photos.find_by(taken_at: date).id}")
        .closest("label").querySelector("svg")).opacity
    JS
    expect([ shown.call(Time.zone.parse("2026-11-02 09:00")), shown.call(Time.zone.parse("2026-11-12 09:00")) ])
      .to eq(%w[1 0])
    fill_in "Une question, une remarque ? (facultatif)", with: "Taches brunes ?"
    click_on "Lancer l'analyse"
    within("dialog#modal-dialog[open]") { expect(page).to have_content("Analyse lancée") }
    perform_enqueued_jobs
    refresh
    expect(page).to have_no_css("dialog#modal-dialog[open]")

    # Restarted from the plant page, where the failed analysis is summed up: followed in the panel.
    @fake_plant_analyzer.error = nil
    expect(page).to have_content("L'analyse n'a pas abouti")
    click_on "Relancer l'analyse"
    within("dialog#modal-dialog[open]") { expect(page).to have_content("Analyse lancée") }
    expect(plant.analyses.pending.sole).to have_attributes(user_note: "Taches brunes ?", photos: [ older ])

    perform_enqueued_jobs
    refresh
    expect(page).to have_content("À surveiller")
  end

  it "accepts the species, the watering interval and an action proposed by the AI" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    plant = create(:plant, :watered, household: user.households.first, name: "Citronnier", interval_days: 7)
    create(:photo, plant:, taken_at: Time.zone.parse("2026-11-12 09:00"))

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_plant("Citronnier")
    click_on "Nouvelle analyse"
    click_on "Lancer l'analyse"
    perform_enqueued_jobs
    refresh
    click_on "Voir l'analyse"

    # The proposals are taken in the panel...
    within("dialog#modal-dialog[open]") do
      expect(page).to have_content("Citrus limon (Citronnier) · identification sûre")
      click_on "Enregistrer l'espèce"
      expect(page).to have_content("Espèce enregistrée : Citrus limon.")
      expect(page).to have_content("Retenue")
      click_on "Appliquer"
      expect(page).to have_content("Arrosage réglé : tous les 4 jours.")
      expect(page).to have_content("Appliqué")
      click_on "Ajouter « Pailler le pied » aux tâches"
      expect(page).to have_content("Tâche ajoutée : Pailler le pied.")
      expect(page).to have_content("Ajouté", count: 1)
      expect(page).to have_no_button("Ajouter « Pailler le pied » aux tâches")
    end

    # ... and show on the plant page behind, refreshed once the panel is closed.
    close_dialog
    expect(page).to have_css("header .italic", text: "Citrus limon")
    within("section[aria-labelledby='watering']") { expect(page).to have_content("Tous les 4 jours") }
    within("section[aria-labelledby='tasks']") { expect(page).to have_content("Pailler le pied") }
    expect(page).to have_no_content("propositions à valider")

    # The task keeps how to do it, read weeks later.
    within("section[aria-labelledby='tasks']") { click_link "Pailler le pied" }
    within("section[aria-labelledby='task-how']") do
      expect(page).to have_content("Une couche de paillis garde la terre fraîche.")
      expect(page).to have_content("Proposée par l’analyse du")
    end
  end

  it "asks follow-up questions on an analysis, one of them with a new photo" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    plant = create(:plant, :watered, household: user.households.first, name: "Citronnier")
    create(:plant_analysis, :with_proposals, plant:)

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_plant("Citronnier")
    click_on "Voir l'analyse"

    within("dialog#modal-dialog[open]") do
      find("summary", text: "Poser une question").click
      fill_in "Une question sur cette analyse ?", with: "Quel paillis utiliser ?"
      attach_file "Joindre une photo (facultatif)", picture("plant.png")
      click_on "Envoyer la question"
      expect(page).to have_content("Question envoyée")
      expect(page).to have_content("Réponse en cours")
      expect(page).to have_css("img[alt='Photo jointe du lun 16 nov.']")
      expect(page).to have_no_button("Envoyer la question")
    end

    perform_enqueued_jobs
    refresh
    click_on "Voir l'analyse"
    within("dialog#modal-dialog[open]") do
      expect(page).to have_content(FakePlantAnalyzer::FOLLOW_UP)
      @fake_plant_analyzer.follow_up = "Une fois par semaine suffit."
      find("summary", text: "Poser une question").click
      fill_in "Une question sur cette analyse ?", with: "Et l'engrais ?"
      click_on "Envoyer la question"
      expect(page).to have_content("Question envoyée")
    end
    expect(@fake_plant_analyzer.calls.last[:images].size).to eq(2)

    perform_enqueued_jobs
    refresh
    click_on "Voir l'analyse"
    within("dialog#modal-dialog[open]") { expect(page).to have_content("Une fois par semaine suffit.") }
    expect(@fake_plant_analyzer.calls.last[:text]).to include("You: #{FakePlantAnalyzer::FOLLOW_UP}")
    close_dialog
    open_plant_tab("Photos")
    within("section[aria-labelledby='photos']") { expect(page).to have_css("img", count: 2) }
  end
end
