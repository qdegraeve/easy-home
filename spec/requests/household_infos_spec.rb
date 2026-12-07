require "rails_helper"

# Practical information of the house (UX review v3, "Infos pratiques"): grouped by the catalogue, a sensitive value
# masked, values encrypted at rest and kept out of the logs; members only for now (guests: PR "Infos et invités").
RSpec.describe "Household infos", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def info(kind, title, value, **attributes)
    household.infos.create!(kind:, title:, value:, **attributes)
  end

  it "redirects a visitor to the sign in form" do
    get household_infos_path

    expect(response).to redirect_to(new_session_path)
  end

  it "lists the infos by group of the catalogue, a sensitive value masked until Afficher, every value to copy" do
    info("meter", "Compteur électrique", "123456", detail: "Garage, à gauche de la porte")
    info("wifi", "Wi-Fi", "mot-de-passe", detail: "Maison-Test", sensitive: true)
    info("entry_code", "Code du portail", "4821", sensitive: true)
    sign_in

    get household_infos_path

    page = response.parsed_body
    # The groups of infos, not the inventory of Maison beside them (a computer).
    expect(page.css("main section:not([aria-labelledby=inventory]) h2").map { |heading| heading.text.squish })
      .to eq([ "Internet", "Entrer dans la maison", "Compteurs et contacts" ])
    wifi = page.at_css("section[aria-labelledby=infos-internet] li")
    expect(wifi.text.squish).to include("Wi-Fi", "Réseau · Maison-Test", "Mot de passe ••••••", "Afficher", "Sensible")
    expect(wifi.at_css("[data-secret-target=value]")["class"]).to include("hidden")
    meter = page.at_css("section[aria-labelledby=infos-house] li")
    expect(meter.at_css("[data-secret-target=value]").text).to eq("123456")
    expect(meter.at_css("[data-secret-target=mask]")).to be_nil
    expect(meter.at_css("button[aria-label='Copier : Compteur électrique, Numéro']")).to be_present
  end

  it "asks which kind first, then prefills its name, with the labels of the kind, Sensible unchecked" do
    sign_in

    get new_household_info_path
    expect(response.parsed_body.css("section[aria-labelledby=info-kinds] a").map { |kind| kind.text.squish })
      .to eq([ "Wi-Fi", "Code d'entrée", "Alarme", "Boîte à clés", "Compteur", "Contact utile", "Autre" ])

    get new_household_info_path(kind: "wifi")
    page = response.parsed_body
    expect(page.at_css("input[name='household_info[title]']")["value"]).to eq("Wi-Fi")
    expect(page.at_css("input[name='household_info[sensitive]'][type=checkbox]")["checked"]).to be_nil
    expect(page.css("form label").map { |label| label.text.squish }.first(3))
      .to eq([ "Titre", "Réseau", "Mot de passe" ])

    get new_household_info_path(kind: "meter")
    expect(response.parsed_body.at_css("input[name='household_info[sensitive]'][type=checkbox]")["checked"]).to be_nil
  end

  it "adds, changes and deletes an info, its value encrypted in the database and never in the logs" do
    sign_in

    post household_infos_path, params: { household_info: { kind: "alarm", title: "Alarme", value: "9137",
                                                            sensitive: "1" } }

    added = household.infos.sole
    expect(response).to redirect_to(household_infos_path)
    expect(flash[:notice]).to eq("Info « Alarme » ajoutée.")
    expect(added.value).to eq("9137")
    expect(HouseholdInfo.connection.select_value("SELECT value FROM household_infos")).not_to include("9137")
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    expect(filter.filter("household_info" => { "value" => "9137" }))
      .to eq("household_info" => { "value" => "[FILTERED]" })

    patch household_info_path(added), params: { household_info: { value: "2468", kind: "wifi" } }
    expect(added.reload).to have_attributes(value: "2468", kind: "alarm") # the kind is chosen once

    delete household_info_path(added)
    expect(response).to redirect_to(household_infos_path)
    expect(household.infos).to be_empty
  end

  it "refuses an unknown kind and a missing title, keeping what was typed" do
    sign_in

    post household_infos_path, params: { household_info: { kind: "safe", title: "Coffre", value: "1" } }
    expect(response).to have_http_status(:unprocessable_content)

    post household_infos_path, params: { household_info: { kind: "wifi", title: "", value: "abc" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.at_css("input[name='household_info[value]']")["value"]).to eq("abc")
  end

  it "shows the infos on Maison once there is one, and offers to add one" do
    sign_in

    get house_path
    expect(response.parsed_body.at_css("a[href='#{household_infos_path}']")).to be_nil

    info("contact", "Plombier", "0262 00 00 00")
    get house_path
    expect(response.parsed_body.at_css("a[href='#{household_infos_path}']").text.squish)
      .to include("Infos pratiques 1 info")

    get new_house_item_path
    expect(response.parsed_body.at_css("a[href='#{new_household_info_path}']").text.squish)
      .to include("Une info pratique")
  end

  it "keeps another household's infos out of reach, and a guest's for now" do
    other = create(:household)
    secret = other.infos.create!(kind: "wifi", title: "Wi-Fi", value: "x")
    guest = create(:household_member, household:, role: :guest)
    info("wifi", "Wi-Fi", "mot-de-passe")
    sign_in

    get edit_household_info_path(secret)
    expect(response).to have_http_status(:not_found)
    patch household_info_path(secret), params: { household_info: { value: "y" } }
    expect(response).to have_http_status(:not_found)
    delete household_info_path(secret)
    expect(response).to have_http_status(:not_found)
    expect(secret.reload.value).to eq("x")

    sign_in(guest.user)
    get household_infos_path
    expect(response.body).not_to include("mot-de-passe")

    # Not even a guest given everything: a sensitive info never opens with the rest (decision 5).
    guest.update!(guest_full_access: true)
    get household_infos_path
    expect(response.body).not_to include("mot-de-passe")
    get house_path
    expect(response.parsed_body.at_css("a[href='#{household_infos_path}']")).to be_nil
    expect(response.parsed_body.at_css("a[href='#{new_household_info_path}']")).to be_nil
    post household_infos_path, params: { household_info: { kind: "wifi", title: "Wi-Fi", value: "z" } }
    expect(response).to have_http_status(:forbidden)
  end
end
