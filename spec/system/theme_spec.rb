require "rails_helper"

# Day or night, chosen in the settings for this phone.
RSpec.describe "Theme", type: :system do
  def background
    page.evaluate_script("getComputedStyle(document.body).backgroundColor")
  end

  def phone_prefers(theme)
    page.driver.browser.page.command(
      "Emulation.setEmulatedMedia",
      features: [ { name: "prefers-color-scheme", value: theme } ]
    )
  end

  after { phone_prefers("") }

  it "follows the phone as long as nothing is chosen" do
    phone_prefers("light")
    visit new_session_path
    expect(background).to eq("rgb(255, 248, 232)")
    phone_prefers("dark")
    expect(background).to eq("rgb(15, 18, 56)")
  end

  it "goes dark at once, stays so on the other pages, then comes back to the day" do
    phone_prefers("light")
    create(:user, :with_household, email: "theme@example.com", password: "passwordpassword")
    visit root_path
    fill_in "Ton adresse e-mail", with: "theme@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    open_section("Réglages")
    expect(background).to eq("rgb(255, 248, 232)")

    find("label", text: "Nuit").click
    expect(page).to have_css("html[data-theme=night]")
    expect(background).to eq("rgb(15, 18, 56)")

    visit agenda_path
    expect(background).to eq("rgb(15, 18, 56)")

    visit settings_path
    expect(page).to have_field("Nuit", checked: true, visible: :all)
    find("label", text: "Jour").click
    expect(background).to eq("rgb(255, 248, 232)")
  end
end
