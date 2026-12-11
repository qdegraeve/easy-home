require "rails_helper"

# Critical journey (docs/conception/liste-de-courses.md, § 4 and 8): the salt of the dishwasher added from its task
# sheet; the grandmother who keeps the children given the shopping list, who adds to it.
RSpec.describe "Shopping list from a task, and for a guest", type: :system do
  def sign_in(email)
    visit new_session_path
    fill_in "Ton adresse e-mail", with: email
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
  end

  it "adds the article of a task from its sheet, then gives the list to a guest who adds to it" do
    household = create(:household, name: "Maison")
    manager = create(:household_member, household:, role: :manager, user: create(:user, name: "Quentin")).user
    guest = create(:household_member, household:, role: :guest, user: create(:user, name: "Mamie"))
    task = create(:task, household:, title: "Sel du lave-vaisselle")

    sign_in(manager.email)
    visit task_path(task)
    find("summary", text: "Ajouter aux courses").click
    fill_in "Article à ajouter aux courses", with: "Sel lave-vaisselle"
    click_on "Aux courses"
    expect(page).to have_content("« Sel lave-vaisselle » ajouté aux courses.")
    expect(page).to have_css("h1", text: "Sel du lave-vaisselle")

    visit edit_member_path(guest)
    check "Liste de courses"
    click_on "Enregistrer les accès"
    expect(page).to have_content("Accès de Mamie enregistrés.")

    using_session(:guest) do
      TimeBudget.time_browser_boot { page.driver.browser } # a second Chrome, out of the budget
      sign_in(guest.user.email)
      open_section("Courses")
      expect(page).to have_css("li", text: "Sel lave-vaisselle")
      expect(page).to have_no_link("Nouveau magasin")
      find_field("Ajouter un article…").send_keys("compote", :enter)
      expect(page).to have_css("li", text: "Compote")
    end
    open_section("Courses")
    expect(page).to have_css("li", text: /Compote\s+ajouté par Mamie/)
  end
end
