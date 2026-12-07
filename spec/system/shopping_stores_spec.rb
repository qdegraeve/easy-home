require "rails_helper"

# Critical journey: where to buy (docs/conception/liste-de-courses.md, § 1 and 2). Prepare the shopping of a store
# (one tap on its chip, then a name and Enter per article), note an article on the fly and put it in a store in one
# tap, then give an article its aisle from its sheet.
RSpec.describe "Shopping list stores", type: :system do
  it "prepares the shopping of a new store, notes an article on the fly and puts it there, gives an aisle" do
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    go_to_tab("Courses")
    expect(page).to have_css("h1", text: "Courses")

    click_on "Nouveau magasin"
    fill_in "Nom du magasin", with: "Leclerc"
    click_on "Ajouter le magasin"
    expect(page).to have_content("Magasin « Leclerc » ajouté.")
    expect(page).to have_css("nav[aria-label=Magasins] a[aria-current=true]", text: "Leclerc")
    field = find_field("Ajouter chez Leclerc…")
    field.send_keys("lait", :enter)
    field.send_keys("beurre", :enter)
    expect(page).to have_css("section[aria-labelledby^=store] li", text: "Beurre")
    within(find("section[aria-labelledby^=store]", match: :first)) do
      expect(page).to have_css("h2", text: "LECLERC") # shown in capitals
      expect(page).to have_css("li", text: "Lait")
    end

    click_on "Tout"
    expect(page).to have_css("nav[aria-label=Magasins] a[aria-current=true]", text: "Tout")
    find_field("Ajouter un article…").send_keys("ampoule", :enter)
    expect(page).to have_css("h2", text: "N'IMPORTE OÙ")
    within("[role=group][aria-label='Ranger « Ampoule » chez un magasin']") { click_on "Leclerc" }
    expect(page).to have_no_css("[role=group]")
    expect(page).to have_no_css("h2", text: "N'IMPORTE OÙ")
    expect(page.all("section[aria-labelledby^=store] li").map { |row| row.text.split("\n").first })
      .to eq(%w[Lait Beurre Ampoule])

    click_on "Modifier « Lait »"
    choose "Frais", allow_label_click: true
    click_on "Enregistrer"
    expect(page).to have_content("« Lait » enregistré.")
    expect(page).to have_css("h3", text: "Frais")
    expect(page).to have_css("h3", text: "Sans rayon")
    expect(page.all("h3").map(&:text)).to eq([ "Frais", "Sans rayon" ])
  end
end
