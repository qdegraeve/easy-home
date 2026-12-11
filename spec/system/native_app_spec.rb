require "rails_helper"

# Critical journey: in the Android app (Hotwire Native user agent), the web header and the screen title are hidden;
# the settings, sign out included, open from the native top bar (see docs/tests.md).
RSpec.describe "In the Android app", type: :system do
  before do
    page.driver.add_headers("User-Agent" => "Mozilla/5.0 (Linux; Android 17) Hotwire Native Android")
  end

  it "reaches the notification settings then signs out through the settings, without the web header" do
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"

    expect(page).to have_css("#wall")
    expect(page).to have_no_css("header")
    # The top bar of the app shows the title: the page keeps it for screen readers only (1 px wide).
    expect(page.evaluate_script("document.querySelector('h1').getBoundingClientRect().width")).to be <= 1

    # The settings button is native (top bar of the app): the page it opens.
    visit settings_path
    click_on "Notifications"
    expect(page).to have_css("h1", text: "Notifications")
    expect(page).to have_no_link("← Accueil")

    visit settings_path
    click_on "Se déconnecter"
    within("dialog", text: "Se déconnecter ?") { click_on "Se déconnecter" }

    expect(page).to have_button("Se connecter")
  end

  # The native side of the bridge components (floating button), played by the page: it records what the
  # page sends and answers like the app would.
  FAKE_APP = <<~JS.freeze
    window.appMessages = window.appMessages || []
    window.HotwireNative.web.setAdapter({
      platform: "android",
      supportedComponents: ["button"],
      supportsComponent(component) { return this.supportedComponents.includes(component) },
      receive(message) { window.appMessages.push(message) }
    })
  JS

  it "keeps the actions of a plant in the page, as in a browser, rather than in a menu of the app" do
    page.driver.add_headers("User-Agent" => "Mozilla/5.0 Hotwire Native Android; bridge-components: [button]")
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    plant = create(:plant, :watered, household: user.households.sole, name: "Basilic")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    visit plant_path(plant)
    page.execute_script(FAKE_APP)

    click_on "Modifier"
    click_on "Archiver"
    within("dialog", text: "Les rappels s'arrêtent") { click_on "Archiver" }
    expect(page).to have_content("Plante « Basilic » archivée.")
    expect(page).to have_button("Restaurer")

    click_on "Supprimer"
    within("dialog", text: "Supprimer définitivement") { click_on "Supprimer" }
    expect(page).to have_content("Plante « Basilic » supprimée.")
  end

  it "shows the native Tâche and Analyse buttons on the care tab, and opens the task form from the first" do
    page.driver.add_headers("User-Agent" => "Mozilla/5.0 Hotwire Native Android; bridge-components: [button]")
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    plant = create(:plant, :watered, household: user.households.sole, name: "Basilic")
    create(:photo, plant:)

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    visit plant_path(plant)
    page.execute_script(FAKE_APP)

    expect(page).to have_no_link("Ajouter une tâche") # shown by the app, not in the page
    buttons = page.evaluate_script(<<~JS)
      window.appMessages.filter((message) => message.component == "button").map((message) => message.data)
    JS
    expect(buttons).to contain_exactly(
      include("label" => "Tâche", "order" => 1),
      include("label" => "Analyse", "order" => 2)
    )

    page.execute_script(<<~JS)
      const message = window.appMessages.find((message) => message.data.label == "Tâche")
      window.HotwireNative.web.receive({ ...message, data: {} })
    JS
    expect(page).to have_css("h1", text: "Ajouter une tâche")
  end

  it "keeps the date, cover and delete actions of a photo in sight under it, and still asks before deleting" do
    page.driver.add_headers("User-Agent" => "Mozilla/5.0 Hotwire Native Android; bridge-components: [button]")
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")
    plant = create(:plant, :watered, household: user.households.sole, name: "Basilic")
    photo = create(:photo, plant:)

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    visit plant_photo_path(plant, photo)
    page.execute_script(FAKE_APP)

    # Icons in the page, not in the "⋮" menu of the app.
    expect(page).to have_link("Modifier la date")
    click_on "Utiliser comme photo de couverture"
    expect(page).to have_content("Photo de couverture choisie.")
    expect(page).to have_no_button("Utiliser comme photo de couverture")

    click_on "Supprimer la photo"
    within("dialog") { click_on "Supprimer la photo" }
    expect(page).to have_content("Photo supprimée.")
  end

  # The app's side of the "push" component: it answers with the Firebase token of the phone, once the permission is
  # given (window.pushAllowed), like PushComponent.
  FAKE_PUSH_APP = <<~JS.freeze
    window.pushAllowed = window.pushAllowed || false
    window.HotwireNative.web.setAdapter({
      platform: "android",
      supportedComponents: ["push"],
      supportsComponent(component) { return this.supportedComponents.includes(component) },
      receive(message) {
        if (message.event == "enable") window.pushAllowed = true // the user accepts the permission
        const granted = { status: "granted", token: "fcm-phone-1", name: "Pixel 9" }
        const data = window.pushAllowed ? granted : { status: "prompt" }
        if (message.event != "openSettings") setTimeout(() => window.HotwireNative.web.receive({ ...message, data }))
      }
    })
  JS

  it "registers this phone from the Notifications page, then again by itself in a new session" do
    page.driver.add_headers("User-Agent" => "Mozilla/5.0 Hotwire Native Android; bridge-components: [push]")
    user = create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")

    visit root_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
    visit edit_notification_settings_path
    page.execute_script(FAKE_PUSH_APP)

    # Nothing asked before the user's own move: no permission, no phone.
    expect(page).to have_no_content("Mettez l'app à jour")
    expect(user.push_devices).to be_empty
    click_on "Recevoir les notifications sur ce téléphone"
    expect(page).to have_content("1 téléphone reçoit les notifications.")
    expect(page).to have_no_button("Recevoir les notifications sur ce téléphone")
    expect(ApplicationPushDevice.sole).to have_attributes(
      token: "fcm-phone-1",
      name: "Pixel 9",
      owner: user.sessions.sole
    )

    # Signed out, the phone is forgotten; signed in again, any page of the app registers it again.
    visit settings_path
    click_on "Se déconnecter"
    within("dialog", text: "Se déconnecter ?") { click_on "Se déconnecter" }
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    expect(page).to have_css("#wall")
    page.execute_script("window.pushAllowed = true")
    page.execute_script(FAKE_PUSH_APP)
    page.document.synchronize { raise Capybara::ExpectationNotMet unless ApplicationPushDevice.count == 1 }
    expect(ApplicationPushDevice.sole.owner).to eq(user.sessions.sole)
  end
end
