require "rails_helper"

# Critical journey: the shopping list (docs/conception/liste-de-courses.md). Filling it must be immediate: a name,
# Enter, and the next one at once, the field empty and still focused (the keyboard stays open on a phone), what is
# being typed kept when the list refreshes.
RSpec.describe "Shopping list", type: :system do
  def field
    find_field("Ajouter un article…")
  end

  def sign_in(email)
    visit root_path
    fill_in "Ton adresse e-mail", with: email
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Courses")
    expect(page).to have_css("h1", text: "Courses")
  end

  def rows
    page.all("main li").map { |row| row.text.split("\n").first }
  end

  it "adds articles in a row, never twice, checks them, changes one, clears the basket and brings it back" do
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Courses")
    expect(page).to have_css("h1", text: "Courses")
    expect(page).to have_content("Rien à acheter")

    field.send_keys("lait", :enter)
    field.send_keys("3 avocats", :enter)
    field.send_keys("café", :enter, "beu")
    expect(page).to have_css("li", text: "Café")
    expect(rows).to eq([ "Lait", "Avocats", "Café" ])
    expect(find_field("Quantité de « Avocats »").value).to eq("3")
    expect(field.value).to eq("beu")
    expect(page.evaluate_script("document.activeElement.name")).to eq("shopping_item[name]")
    field.send_keys("rre", :enter)
    expect(page).to have_css("li", text: "Beurre")
    expect(field.value).to eq("")

    # An amount with its unit, and the singular of an article already there (never a second line).
    field.send_keys("500g de riz", :enter)
    expect(page).to have_field("Quantité de « Riz »", with: "500 g")
    field.send_keys("avocat x5", :enter)
    expect(page).to have_field("Quantité de « Avocat »", with: "5")
    expect(rows).to eq([ "Lait", "Avocat", "Café", "Beurre", "Riz" ])
    click_on "Retirer « Riz » de la liste"
    expect(page).to have_no_css("li", text: "Riz")

    # On a phone, a checked article goes to the basket, hidden behind its button: only its number grows.
    click_on "Cocher « Lait »"
    expect(page).to have_button("Panier : 1 article")
    expect(page).to have_no_button("Décocher « Lait »")
    click_on "Cocher « Café »"
    click_on "Panier : 2 articles"
    within("dialog#basket") { click_on "Remettre « Café » dans la liste" }
    expect(page).to have_button("Panier : 1 article")
    within("dialog#basket") { expect(page).to have_no_content("Café") } # still open
    click_on "Fermer le panier"
    field.send_keys("Lait", :enter)
    expect(page).to have_no_css("button[aria-haspopup=dialog]")
    expect(rows).to eq([ "Lait", "Avocat", "Café", "Beurre" ])

    # The quantity, typed in the row: saved on Enter, or when the field is left.
    find_field("Quantité de « Avocat »").fill_in(with: "4").send_keys(:enter)
    find_field("Quantité de « Café »").fill_in(with: "500 g")
    field.click
    expect(page).to have_field("Quantité de « Café »", with: "500 g")
    expect(page).to have_css("[data-background-submit-sent='500 g']") # sent when the field was left
    expect(page).to have_no_css("[data-controller~=background-submit][aria-busy]") # and saved
    expect(ShoppingItem.order(:created_at).pluck(:name, :quantity).first(3))
      .to eq([ [ "Lait", nil ], [ "Avocat", "4" ], [ "Café", "500 g" ] ])

    click_on "Cocher « Lait »"
    click_on "Panier : 1 article"
    click_on "Vider le panier"
    expect(page).to have_content("1 article retiré de la liste.")
    expect(page).to have_no_css("button[aria-haspopup=dialog]")
    within("#toasts") { click_on "Annuler" }
    expect(page).to have_content("1 article remis dans le panier.")
    expect(page).to have_button("Panier : 1 article")

    # The cross of the open basket closes it: its "Annuler" is under no dialog.
    click_on "Cocher « Avocat »"
    click_on "Panier : 2 articles"
    within("dialog#basket") { click_on "Retirer « Lait » de la liste" }
    within("#toasts") { click_on "Annuler" }
    expect(page).to have_button("Cocher « Lait »")

    # The cross takes it out at once, without buying it; Annuler brings it back with its quantity.
    click_on "Retirer « Café » de la liste"
    expect(page).to have_no_css("li", text: "Café")
    expect(page).to have_content("« Café » retiré de la liste.")
    within("#toasts") { click_on "Annuler" }
    expect(page).to have_field("Quantité de « Café »", with: "500 g")

    click_on "Modifier « Café »"
    click_on "Retirer de la liste"
    expect(page).to have_content("« Café » retiré de la liste.")
    expect(page).to have_no_css("li", text: "Café")
  end

  it "shows on the phone of another member, without reloading, what one adds, checks and clears" do
    quentin = create(:user, :with_household, email: "quentin@example.com", name: "Quentin")
    create(:household_member, household: quentin.households.sole, role: :member,
                              user: create(:user, email: "lea@example.com", name: "Léa"))
    using_session(:lea) do
      TimeBudget.time_browser_boot { page.driver.browser } # a second Chrome, out of the budget
      sign_in("lea@example.com")
    end
    sign_in("quentin@example.com")

    field.send_keys("lait", :enter)
    expect(page).to have_css("li", text: "Lait")
    using_session(:lea) do
      expect(page).to have_css("li", text: "ajouté par Quentin")
      click_on "Cocher « Lait »"
      expect(page).to have_button("Panier : 1 article")
    end

    click_on "Panier : 1 article"
    click_on "Vider le panier"
    expect(page).to have_content("1 article retiré de la liste.")
    using_session(:lea) do
      expect(page).to have_no_css("button[aria-haspopup=dialog]")
      expect(page).to have_content("Rien à acheter")
    end
  end
  it "keeps a check made without network, says it waits, and sends it when the network is back" do
    household = create(:user, :with_household, email: "quentin@example.com").households.sole
    milk = create(:shopping_item, household:, name: "Lait")
    sign_in("quentin@example.com")

    field.send_keys("beu")
    page.driver.browser.network.emulate_network_conditions(offline: true)
    click_on "Cocher « Lait »"
    expect(page).to have_css("[role=status]", text: "Pas de réseau : 1 coche partira à son retour")
    expect(page).to have_button("Décocher « Lait »")
    expect(page).to have_button("Panier : 1 article")
    expect(page).to have_no_css("[role=alert]")
    expect(field.value).to eq("beu")
    expect(milk.reload).not_to be_checked
    # The basket was empty: it opens all the same, and says the check waits.
    click_on "Panier : 1 article"
    within("dialog#basket") { expect(page).to have_content("Pas de réseau : 1 coche partira à son retour") }
    click_on "Fermer le panier"

    page.driver.browser.network.emulate_network_conditions(offline: false)
    expect(page).to have_no_css("[role=status]")
    click_on "Panier : 1 article"
    within("dialog#basket") { expect(page).to have_button("Remettre « Lait » dans la liste") }
    expect(milk.reload).to be_checked
  end
end
