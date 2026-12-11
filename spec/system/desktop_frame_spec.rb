require "rails_helper"

# Critical journey: on a computer, the sections are in a rail beside the page, with the wall at the top and
# the settings at the bottom; "Ajouter une tâche" is in the banner of the page, and its form has its labels on the left and "Annuler".
RSpec.describe "The app on a computer", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  after { travel_back }

  # A computer: the window is resized once the browser is up, back to the phone of the other specs afterwards.
  after { page.current_window.resize_to(390, 844) }

  it "moves around from the rail and adds a task from the banner of the page" do
    user = create(:user, email: "quentin@example.com", password: "passwordpassword")
    create(:household_member, user:, household: create(:household, name: "Maison du lagon"))

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
    page.current_window.resize_to(1280, 900)

    # The wall has the whole window; the pages, the sections beside them.
    expect(page).to have_no_css("nav[aria-label=Sections]")
    open_section("Aujourd'hui")
    expect(page).to have_css("nav[aria-label=Sections] a[aria-current=page]", text: "Aujourd'hui")
    within("nav[aria-label=Sections]") { expect(page).to have_link("Le mur", href: root_path) }

    # Drawings alone, over which the name of a section shows: here with the keyboard, the browser of the CI having no
    # pointer (hover: none).
    agenda = find("nav[aria-label=Sections] a", text: "Agenda")
    expect(agenda.evaluate_script("this.offsetWidth")).to eq(84)
    find("nav[aria-label=Sections] a", text: "Plantes").send_keys(:tab)
    expect(page).to have_css("nav[aria-label=Sections] a:focus-visible", text: "Agenda")
    expect(agenda.evaluate_script("this.offsetWidth")).to be > 250

    click_on "Ajouter une tâche"
    expect(page).to have_css("h1", text: "Ajouter une tâche")
    # The form on one readable column, its labels on the left of their fields; "Annuler" back where it was opened.
    label, field = [ "label[for=task_title]", "#task_title" ].map do |selector|
      page.evaluate_script("document.querySelector('#{selector}').getBoundingClientRect().toJSON()")
    end
    expect(field["left"]).to be > label["right"]
    expect(field["top"]).to be < label["bottom"]
    click_on "Annuler"
    expect(page).to have_css("h1", text: "Aujourd'hui")
    click_on "Ajouter une tâche"
    # Opened again: Turbo shows its cached copy first, typing in it would be lost.
    expect(page).to have_no_css("html[data-turbo-preview]")
    expect(page).to have_css("h1", text: "Ajouter une tâche")
    fill_in "Tâche", with: "Changer les draps"
    choose "Une fois", allow_label_click: true
    click_on "Ajouter la tâche"
    expect(page).to have_content("Tâche « Changer les draps » ajoutée.")
    expect(page).to have_css("h1", text: "Aujourd'hui")

    click_on "Réglages"
    expect(page).to have_css("h1", text: "Réglages")
    expect(page).to have_css("a[aria-current=page]", text: "Réglages")

    click_on "Mes foyers"
    expect(page).to have_css("h1", text: "Mes foyers")
  end

  # Critical journey: Aujourd'hui on two columns, what is to do on the left, the next days on the right; a day opens
  # in a dialog, the history is a button of the header.
  it "shows today beside the next days, opens one of them, then the history" do
    travel_to(Time.zone.parse("2026-11-18 10:00"))
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    { "Purger les radiateurs" => "2026-11-18", "Nettoyer le skimmer" => "2026-11-21" }.each do |title, due_on|
      task = create(:task, household: user.households.sole, title:, template_key: nil, recurrence_type: "once",
                           recurrence_config: { "due_on" => due_on })
      task.occurrences.create!(due_at: Date.parse(due_on).in_time_zone)
    end

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
    page.current_window.resize_to(1280, 900)

    open_section("Aujourd'hui")
    expect(find("section[aria-labelledby=due-today]")).to have_content("Purger les radiateurs")
    next_days = find("section[aria-labelledby=next-days]")
    # Side by side: the next days start level with the list, on its right.
    left, right = %w[due-today next-days].map do |id|
      page.evaluate_script("document.querySelector('section[aria-labelledby=#{id}]').getBoundingClientRect().toJSON()")
    end
    expect(right["left"]).to be > left["right"]
    expect(right["top"]).to be_within(40).of(left["top"])

    within(next_days) { find("a#next-day-2026-11-21", text: "Nettoyer le skimmer").click }
    within("dialog#modal-dialog[open]") { expect(page).to have_css("h1", text: "Samedi 21 novembre") }
    find("dialog#modal-dialog[open]").send_keys(:escape)
    expect(page).to have_no_css("dialog#modal-dialog[open]")

    click_on "Historique"
    expect(page).to have_css("h1", text: "Historique")
  end
end
