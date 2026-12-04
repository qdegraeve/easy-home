require "rails_helper"

# Critical journey: on a computer, the sections are in a sidebar that also names the app and the household and opens
# the settings, with no header at the top; "Ajouter une tâche" is a button in the header of the page instead of the
# floating "+" of a phone.
RSpec.describe "The app on a computer", type: :system do
  # A computer: the window is resized once the browser is up, back to the phone of the other specs afterwards.
  after { page.current_window.resize_to(390, 844) }

  it "moves around from the sidebar and adds a task from the header of the page" do
    user = create(:user, email: "quentin@example.com", password: "passwordpassword")
    create(:household_member, user:, household: create(:household, name: "Maison du lagon"))

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("h1", text: "Aujourd'hui")
    page.current_window.resize_to(1280, 900)

    expect(page).to have_no_css("header")
    expect(page).to have_no_css("#add-task")
    expect(page).to have_link("Easy Home", href: root_path)
    expect(page).to have_css("nav[aria-label=Sections] a[aria-current=page]", text: "Tâches")

    click_on "Ajouter une tâche"
    expect(page).to have_css("h1", text: "Ajouter une tâche")
    fill_in "Tâche", with: "Changer les draps"
    choose "Une fois", allow_label_click: true
    click_on "Ajouter la tâche"
    expect(page).to have_content("Tâche « Changer les draps » ajoutée.")
    expect(page).to have_css("h1", text: "Aujourd'hui")

    click_on "Réglages"
    expect(page).to have_css("h1", text: "Réglages")
    expect(page).to have_css("a[aria-current=page]", text: "Réglages")

    click_on "Maison du lagon"
    expect(page).to have_css("h1", text: "Mes foyers")
  end
end
