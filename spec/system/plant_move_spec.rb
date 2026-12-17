require "rails_helper"

# Critical journey: a plant dragged to another location from the list of plants (ADR 0032).
RSpec.describe "Moving a plant", type: :system do
  it "drags a plant to an empty location, then out of any location" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    household = user.households.first
    terrasse = create(:location, household:, name: "Terrasse")
    salon = create(:location, household:, name: "Salon")
    create(:plant, :watered, household:, name: "Basilic", location: terrasse)
    create(:plant, :watered, household:, name: "Menthe", location: terrasse)

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Plantes")
    # Every plant has a location: "Sans emplacement" waits for one all the same.
    within(location_section(salon)) { expect(page).to have_content("Glisse une plante ici") }
    within(location_section(nil)) { expect(page).to have_content("Glisse une plante ici") }

    drag_plant("Basilic", to: salon)

    expect(page).to have_content("« Basilic » déplacée : Salon.")
    within(location_section(salon)) do
      expect(page).to have_link("Basilic")
      expect(page).to have_no_content("Glisse une plante ici")
    end
    within(location_section(terrasse)) { expect(page).to have_no_link("Basilic") }

    drag_plant("Basilic", to: nil)

    expect(page).to have_content("« Basilic » déplacée : Sans emplacement.")
    within(location_section(nil)) { expect(page).to have_link("Basilic") }
    within(location_section(salon)) { expect(page).to have_content("Glisse une plante ici") }
  end

  def location_section(location)
    "section[aria-labelledby='#{location ? "location-#{location.id}" : 'location-none'}']"
  end

  # Pressed on the row, moved a little, then over the list of the location in several steps (as a hand does), and
  # released there. The page of a phone holds the few locations of the spec: no scroll.
  def drag_plant(name, to:)
    # The page itself, rendered, with its lists ready: a press on a preview, or during a render, starts no drag.
    expect(page).to have_no_css("html[data-turbo-preview]")
    expect(page).to have_no_css("html[aria-busy]")
    row = find_link(name)
    list = find(location_section(to)).find("ul")
    mouse = page.driver.browser.mouse
    from_x, from_y = center_of(row)
    to_x, to_y = center_of(list)
    mouse.move(x: from_x, y: from_y).down
    # A few pixels first: the drag starts past them (a click below them still opens the plant).
    mouse.move(x: from_x + 10, y: from_y + 10, steps: 3)
    expect(page).to have_css(".sortable-fallback")
    mouse.move(x: to_x, y: to_y, steps: 10)
    # Sortable looks for the list under the pointer every 50 ms: released once the row has come into it.
    expect(list).to have_css("li.opacity-40")
    mouse.up
  end

  def center_of(node)
    page.evaluate_script(<<~JS, node)
      (function(element) {
        const rect = element.getBoundingClientRect()
        return [rect.left + rect.width / 2, rect.top + rect.height / 2]
      })(arguments[0])
    JS
  end
end
