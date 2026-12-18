require "rails_helper"

# Critical journey: without a household, the app is unusable (see docs/tests.md).
RSpec.describe "Households", type: :system do
  it "creates a first household on first sign in, then adds a second one and switches" do
    create(:user, email: "quentin@example.com", password: "passwordpassword")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"

    expect(page).to have_css("h1", text: "Créer un foyer")
    fill_in "Nom du foyer", with: "Maison"
    click_on "Créer le foyer"

    expect(page).to have_content("Foyer « Maison » créé.")
    expect(page).to have_css("#wall")

    visit settings_path # the toast is over its poster for a moment
    click_on "Mes foyers"
    click_on "+ Nouveau foyer"
    fill_in "Nom du foyer", with: "Case des Hauts"
    click_on "Créer le foyer"
    within("#wall section", text: "Réglages") { expect(page).to have_content("Case des Hauts") }

    visit households_path
    click_on "Choisir"

    within("#wall section", text: "Réglages") { expect(page).to have_content("Maison") }
    expect(page).to have_no_content("Case des Hauts")
  end

  describe "changing household in one gesture" do
    it "opens Changer de foyer from the Agenda, then stays in the Agenda of the household chosen" do
      user = create(:user, email: "quentin@example.com", password: "passwordpassword")
      create(:household_member, user:, household: create(:household, name: "La Case"))
      paul = create(:household, name: "Maison de Paul")
      create(:household_member, user:, role: :guest, household: paul, access_ends_on: Time.zone.today + 30)
      sign_in_through_the_form("quentin@example.com")

      visit agenda_path
      expect(page).to have_css("header h1", text: "Agenda")
      click_on "Changer de foyer, foyer actuel : La Case"

      within("dialog#modal-dialog[open]") do
        expect(page).to have_css("h1", text: "Changer de foyer")
        expect(page).to have_css("[aria-current=true]", text: "La Case")
        expect(page).to have_content("Gestionnaire")
        expect(page).to have_content(/Maison de Paul\s+Invité · jusqu'au/)
        expect(page).to have_link("Gérer mes foyers", href: households_path)
        click_on "Maison de Paul"
      end

      expect(page).to have_css("header h1", text: "Agenda")
      expect(page).to have_current_path(agenda_path)
      expect(page).to have_button("Changer de foyer, foyer actuel : Maison de Paul")
    end

    it "shows no household line to an account with a single household" do
      create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
      sign_in_through_the_form("quentin@example.com")

      visit agenda_path

      expect(page).to have_css("header h1", text: "Agenda")
      expect(page).to have_no_css("button[aria-label^='Changer de foyer']")
    end
  end

  describe "opening a sheet of another household" do
    it "makes that household active from a link, then goes back to the previous one" do
      user = create(:user, email: "quentin@example.com", password: "passwordpassword")
      create(:household_member, user:, household: create(:household, name: "La Case"))
      paul = create(:household, name: "Maison de Paul")
      create(:household_member, user:, household: paul)
      task = create(:task, household: paul, title: "Sortir la poubelle jaune", template_key: nil)
      create(:task_occurrence, task:, due_at: Time.current.beginning_of_day)
      sign_in_through_the_form("quentin@example.com")

      visit task_path(task)

      expect(page).to have_css("h1", text: "Sortir la poubelle jaune")
      expect(page).to have_css("#toasts", text: "Tu es dans le foyer Maison de Paul.")
      click_on "Revenir à La Case"

      expect(page).to have_current_path(house_tasks_path)
      expect(page).to have_button("Changer de foyer, foyer actuel : La Case")
    end

    it "signals the other household on Aujourd'hui, then goes there" do
      user = create(:user, email: "quentin@example.com", password: "passwordpassword")
      create(:household_member, user:, household: create(:household, name: "La Case"))
      paul = create(:household, name: "Maison de Paul")
      create(:household_member, user:, household: paul)
      task = create(:task, household: paul, title: "Sortir la poubelle jaune", template_key: nil)
      create(:task_occurrence, task:, due_at: Time.current.beginning_of_day)
      sign_in_through_the_form("quentin@example.com")

      visit today_path
      expect(page).to have_css("#other-households", text: "Maison de Paul aussi : 1 tâche aujourd'hui")
      click_on "Y aller : Maison de Paul"

      expect(page).to have_current_path(today_path)
      expect(page).to have_content("Sortir la poubelle jaune")
      expect(page).to have_no_css("#other-households", text: "Maison de Paul")
    end
  end

  def sign_in_through_the_form(email)
    visit root_path
    fill_in "Ton adresse e-mail", with: email
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
  end
end
