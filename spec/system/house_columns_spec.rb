require "rails_helper"

# Critical journey: on a computer, Maison opens its lists in columns, like the column view of the Finder: Maison
# narrows to a column beside the list, its row marked, and a sheet opens beside its list; the breadcrumb and
# Escape lead back. A phone is unchanged.
RSpec.describe "Maison in columns on a computer", type: :system do
  after { page.current_window.resize_to(390, 844) }

  it "opens a list beside Maison and comes back with the breadcrumb or Escape" do
    user = create(:user, email: "quentin@example.com", password: "passwordpassword")
    household = create(:household, name: "Maison du lagon")
    create(:household_member, user:, household:)
    create(:photo, plant: create(:plant, :watered, household:, name: "Monstera"))
    create(:equipment, household:, kind: "dishwasher", name: "Lave-vaisselle")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("h1", text: "Aujourd'hui")
    page.current_window.resize_to(1280, 900)

    click_on "Maison"
    expect(page).to have_css("h1", text: "Maison")
    click_on "Plantes"
    expect(page).to have_css("h1", text: "Plantes")
    crumbs = "nav[aria-label=\"Fil d'Ariane\"]"
    expect(page).to have_css("#{crumbs} [aria-current=page]", text: "Plantes")
    # Maison beside the list, as a column: its row of the list marked.
    expect(page).to have_css("h2", text: "Maison")
    expect(page).to have_css("a[aria-current=true]", text: "Plantes")
    # The plants in a block per location, each with its photo.
    expect(page).to have_css("section[aria-labelledby=location-none] li", text: "Monstera")
    expect(page).to have_css("section[aria-labelledby=location-none] li img")

    # A sheet: the list narrows to a column beside it, the plant marked; Maison steps out.
    click_on "Monstera"
    expect(page).to have_css("h1", text: "Monstera")
    expect(page).to have_css("#{crumbs} [aria-current=page]", text: "Monstera")
    expect(page).to have_css("a[aria-current=page]", text: "Monstera")
    expect(page).to have_no_css("h2", text: "Maison")
    # No tabs on a computer: all the parts of the sheet at once.
    expect(page).to have_css("h2", text: "Journal")
    expect(page).to have_css("h2", text: "Suivi photo")
    expect(page).to have_no_css("nav[aria-label='Parties de la fiche']", visible: :visible)
    find("body").send_keys(:escape)
    expect(page).to have_css("h1", text: "Plantes")

    find("body").send_keys(:escape)
    expect(page).to have_no_css(crumbs)
    expect(page).to have_css("h1", text: "Maison")

    click_on "Équipements"
    expect(page).to have_css("h1", text: "Équipements")
    find("table a", text: "Lave-vaisselle").click
    expect(page).to have_css("h1", text: "Lave-vaisselle")
    expect(page).to have_css("aside a[aria-current=page]", text: "Lave-vaisselle")
    find("body").send_keys(:escape)
    expect(page).to have_css("h1", text: "Équipements")
    within(crumbs) { click_on "Maison" }
    expect(page).to have_css("h1", text: "Maison")

    # A phone: the list alone, with its own link back.
    page.current_window.resize_to(390, 844)
    click_on "Plantes"
    expect(page).to have_css("h1", text: "Plantes")
    expect(page).to have_no_css(crumbs, visible: :visible)
    expect(page).to have_no_css("h2", text: "Maison", visible: :visible)
    expect(page).to have_link("← Maison")
    # A sheet keeps its tabs: one part at a time.
    click_on "Monstera"
    expect(page).to have_css("nav[aria-label='Parties de la fiche']")
    expect(page).to have_no_css("h2", text: "Journal", visible: :visible)
    click_on "Historique"
    expect(page).to have_css("h2", text: "Journal")
  end
end
