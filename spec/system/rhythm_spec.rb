require "rails_helper"

# Critical journey: a task on some days of the week (UX review v3, "Certains jours"), checked with the preview of its
# next dates before saving, then edited with its days kept.
RSpec.describe "Rhythm of a task", type: :system do
  include ActiveSupport::Testing::TimeHelpers

  # Monday November 16th 2026.
  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  def expect_preview(rule, dates)
    within("#rhythm_preview") do
      expect(page).to have_css("p", text: rule, exact_text: true)
      expect(page).to have_content(dates)
    end
  end

  it "adds the pool on Monday, Wednesday and Saturday, previewing its next dates, and keeps the days when edited" do
    create(:user, :with_household, email: "quentin@example.com", password: "passwordpassword")

    visit new_task_path
    fill_in "Ton adresse e-mail", with: "quentin@example.com"
    fill_in "Ton mot de passe", with: "passwordpassword"
    click_on "Se connecter"
    visit new_task_path
    fill_in "Tâche", with: "Nettoyer la piscine"
    expect(page).to have_field("Date", with: "2026-11-16")
    expect(page).to have_no_css("#rhythm_preview p") # "Une fois": the date says it all

    choose "Certains jours", allow_label_click: true
    expect_preview("Chaque semaine, le lundi", "Prochaines fois : lun 16 nov., lun 23 nov. et lun 30 nov.")
    check "lundi", allow_label_click: true
    check "mercredi", allow_label_click: true
    check "samedi", allow_label_click: true
    expect_preview("Chaque semaine, le lundi, mercredi et samedi", "lun 16 nov., mer 18 nov. et sam 21 nov.")
    click_on "Ajouter la tâche"
    expect(page).to have_content("Chaque semaine, le lundi, mercredi et samedi · aujourd'hui")

    click_link "Nettoyer la piscine", match: :first
    click_on "Modifier"
    expect(page).to have_checked_field("Certains jours")
    expect(page).to have_checked_field("mercredi")
    expect(page).to have_unchecked_field("mardi")
    uncheck "samedi", allow_label_click: true
    expect_preview("Chaque semaine, le lundi et mercredi", "lun 16 nov., mer 18 nov. et lun 23 nov.")
    click_on "Enregistrer"
    expect(page).to have_content("Chaque semaine, le lundi et mercredi")
  end
end
