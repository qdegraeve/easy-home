# Moving around the app in system specs, as a user does: through the tab bar.
module NavigationHelpers
  def go_to_tab(name)
    within("nav[aria-label=Sections]") { click_on name }
    # Turbo may show the cached copy of the page first (a preview), then replace it: a click on the copy would land on
    # a detached element ("elementFromPoint is not a function" in Cuprite). Wait for the page itself.
    expect(page).to have_no_css("html[data-turbo-preview]")
  end

  # The house page itself, waited for: a click right after the tab could land on the page it replaces (an element
  # detached by Turbo, "elementFromPoint is not a function" in Cuprite).
  def open_house
    go_to_tab("Maison")
    expect(page).to have_css("h1", text: "Maison")
  end

  # The history, the second view of the Tâches tab, waited for (same reason).
  def open_history
    go_to_tab("Tâches")
    expect(page).to have_css("h1", text: "Aujourd'hui")
    within("nav[aria-label='Vues des tâches']") { click_on "Historique" }
    expect(page).to have_css("h1", text: "Historique")
  end

  # The agenda, its week view, waited for (same reason).
  def open_agenda
    go_to_tab("Agenda")
    expect(page).to have_css("h1", text: "Agenda")
  end

  # The locations are managed from the list of plants: the only place where they serve.
  def open_locations
    open_house
    click_on "Plantes"
    click_on "Gérer les emplacements"
  end

  def open_plant(name)
    open_house
    click_on "Plantes"
    expect(page).to have_css("h1", text: "Plantes")
    click_on name
    expect(page).to have_css("h1", text: name) # the plant page itself, before a click on one of its tabs
  end

  # Soins / Photos / Historique on the plant page, once it is the page itself: back from another page, Turbo may show
  # its cached copy first (same reason as go_to_tab).
  def open_plant_tab(name)
    expect(page).to have_no_css("html[data-turbo-preview]")
    expect(page).to have_no_css("html[aria-busy]")
    within("nav[aria-label='Parties de la fiche']") { click_on name }
    expect(page).to have_css("nav[aria-label='Parties de la fiche'] a[aria-current=page]", text: name)
  end
end

RSpec.configure do |config|
  config.include NavigationHelpers, type: :system
end
