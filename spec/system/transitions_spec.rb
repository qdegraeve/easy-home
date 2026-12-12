require "rails_helper"

# Critical journey: the posters of the wall grow into their page and go back to their place, for whom did not ask their
# device for less motion (the other specs do, spec/support/capybara.rb).
RSpec.describe "The movement between the pages", type: :system do
  def allow_motion
    page.driver.browser.page.command(
      "Emulation.setEmulatedMedia",
      features: [ { name: "prefers-reduced-motion", value: "no-preference" } ]
    )
  end

  # The movements played: their kind, and what moved.
  def record_movements
    page.execute_script(<<~JS)
      window.movements = []
      const start = document.startViewTransition.bind(document)
      document.startViewTransition = (update) => {
        const transition = start(update)
        transition.ready.then(() => {
          const moved = document.getAnimations().map((animation) => animation.effect.pseudoElement || "")
            .map((name) => name.match(/view-transition-group\\((.+)\\)/)?.[1]).filter(Boolean)
          window.movements.push({ kind: document.documentElement.dataset.transition, moved })
        })
        return transition
      }
    JS
  end

  def movements
    page.evaluate_script("window.movements")
  end

  def settled
    expect(page).to have_no_css("html[data-transition]")
  end

  it "opens a poster, then a plant from its tile, and comes back to the wall" do
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    create(:plant, :watered, household: user.households.sole, name: "Basilic")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
    allow_motion
    record_movements

    within("#wall") { click_link "Plantes", exact: true }
    expect(page).to have_css("h1", text: "Plantes")
    settled
    click_link "Basilic"
    expect(page).to have_css("h1", text: "Basilic")
    settled
    page.go_back
    expect(page).to have_css("h1", text: "Plantes")
    settled
    find("header a[aria-label='Le mur']").click
    expect(page).to have_css("#wall")
    settled

    expect(movements.map { |movement| movement["kind"] }).to eq([ "section", "page", "page", "section" ])
    expect(movements.values_at(0, 3).map { |movement| movement["moved"] }).to all(include("section-plants"))
    expect(movements.values_at(1, 2).map { |movement| movement["moved"] }).to all(include("hero"))
    # Nothing left behind.
    expect(page).to have_no_css(".page-sheet", visible: :all)
    expect(page).to have_no_css("[style*=view-transition-name]", visible: :all)
  end
end
