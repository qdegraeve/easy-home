# Moving around the app in system specs, as a user does: on a phone through the wall, on a computer through the rail.
module NavigationHelpers
  def open_section(name)
    if page.has_css?("nav[aria-label=Sections]", wait: 0)
      within("nav[aria-label=Sections]") { click_on name }
    else
      open_wall
      within("#wall") { click_link name, exact: true }
    end
    expect(page).to have_css("h1", text: name)
    # Turbo may show the cached copy of the page first (a preview), then replace it: a click on the copy would land on
    # a detached element ("elementFromPoint is not a function" in Cuprite). Wait for the page itself.
    expect(page).to have_no_css("html[data-turbo-preview]")
  end

  # From a section, by the button of its banner; from a page below (which leads back to its section), by its address.
  def open_wall
    return if page.has_css?("#wall", wait: 0)

    if page.has_css?("header a[aria-label='Le mur']", wait: 0)
      find("header a[aria-label='Le mur']").click
    else
      visit root_path
    end
    expect(page).to have_css("#wall")
    expect(page).to have_no_css("html[data-turbo-preview]")
  end

  # The history, the second view of Aujourd'hui.
  def open_history
    open_section("Aujourd'hui")
    within("nav[aria-label='Vues des tâches']") { click_on "Historique" }
    expect(page).to have_css("h1", text: "Historique")
  end

  # "Que veux-tu ajouter ?", by the + of the wall.
  def open_add_menu
    open_wall
    within("#wall") { click_link "Ajouter", exact: true }
    expect(page).to have_css("h1", text: "Ajouter")
  end

  # The agenda, its week view.
  def open_agenda
    open_section("Agenda")
  end

  # The locations are managed from the list of plants: the only place where they serve.
  def open_locations
    open_section("Plantes")
    click_on "Gérer les emplacements"
  end

  def open_plant(name)
    open_section("Plantes")
    click_link name
    expect(page).to have_css("h1", text: name) # the plant page itself, before a click on one of its tabs
  end

  # The detail open over a sheet (a panel on a computer, a sheet risen from the bottom on a phone), closed by its button.
  def close_dialog
    within("dialog#modal-dialog[open]") { click_on "Fermer" }
    expect(page).to have_no_css("dialog#modal-dialog[open]")
  end

  # Soins / Photos / Historique on the plant page, once it is the page itself: back from another page, Turbo may show
  # its cached copy first (same reason as open_section).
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
