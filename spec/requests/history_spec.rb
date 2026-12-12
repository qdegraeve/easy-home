require "rails_helper"

RSpec.describe "History", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  # Thursday December 10th 2026.
  around { |example| travel_to(Time.zone.parse("2026-12-10 10:00")) { example.run } }

  let(:user) { create(:user, :with_household, name: "Léa") }
  let(:household) { user.households.sole }
  let(:tom) { create(:household_member, household:, user: create(:user, name: "Tom")).user }

  def task(title, subject: nil, type: "sliding", config: { "interval" => 1, "unit" => "weeks" }, **attributes)
    create(:task, household:, subject:, title:, template_key: nil, recurrence_type: type, recurrence_config: config,
                  **attributes)
  end

  def passage(task, due_on, done_on: due_on, by: user, status: :done)
    task.occurrences.create!(due_at: Date.parse(due_on).in_time_zone, status:, completed_by: (by if status == :done),
                             completed_at: Date.parse(done_on).in_time_zone.change(hour: 18))
  end

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def lines(page)
    page.css("ul#history > li:not([hidden])").map { |line| line.text.squish }
  end

  it "redirects a visitor to the sign in form, and the old journal here" do
    get history_path
    expect(response).to redirect_to(new_session_path)

    get "/journal"
    expect(response).to redirect_to(history_path)
  end

  it "lists one line per task, the most recently done first, who did it, the tasks never done last" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    passage(task("Mesurer le pH", subject: pool), "2026-11-28", by: tom)
    sheets = task("Changer les draps")
    passage(sheets, "2026-11-20")
    passage(sheets, "2026-12-09")
    passage(task("Sortir la poubelle"), "2026-12-07")
    task("Engrais du citronnier")
    task("Ancienne tâche", active: false)
    sign_in

    get history_path

    page = response.parsed_body
    expect(page.at_css("h1").text).to eq("Historique")
    expect(lines(page)).to eq([
      "Changer les draps L Fait hier par toi",
      "Sortir la poubelle L Fait lun 7 par toi",
      "Mesurer le pH Piscine · T Fait le 28 nov. par Tom",
      "Engrais du citronnier Jamais fait"
    ])
    expect(page.at_css("ul#history a")["href"]).to eq(task_path(sheets))
    expect(page.at_css("nav[aria-label=Sections] a[aria-current=true]").text.squish).to eq("Aujourd'hui")
    expect(page.at_css("nav[aria-label='Vues des tâches'] a[aria-current=page]").text).to eq("Historique")
  end

  it "says when a task is often late: 3 passages late or missed in 2 months, never for one done when needed" do
    ph = task("Mesurer le pH")
    passage(ph, "2026-10-01", done_on: "2026-10-05") # too old
    passage(ph, "2026-11-01", done_on: "2026-11-03")
    passage(ph, "2026-11-08", status: :missed)
    passage(ph, "2026-11-15")
    ph_late = passage(ph, "2026-11-22", done_on: "2026-11-24")
    salt = task("Remettre du sel", type: "on_demand", config: {})
    3.times { |week| passage(salt, "2026-11-#{10 + week * 7}", done_on: "2026-11-#{11 + week * 7}") }
    sign_in

    get history_path

    page = response.parsed_body
    expect(lines(page)).to eq([ "Remettre du sel L Fait le 25 nov. par toi",
                                "Mesurer le pH L Fait le 24 nov. par toi souvent en retard" ])

    ph_late.update!(completed_at: ph_late.due_at.change(hour: 20))
    get history_path

    expect(lines(response.parsed_body).last).to eq("Mesurer le pH L Fait le 22 nov. par toi")
  end

  it "sums the waterings up on one line, each plant's own found by a search, with the words to search by" do
    %w[Basilic Pétunia].each_with_index do |name, index|
      create(:plant, :watered, household:, name:, interval_days: 3,
                               last_watered_at: Time.zone.parse("2026-12-0#{8 + index} 18:00"))
    end
    task("Nettoyer le filtre", instructions: "Dévisser le capot.")
    TaskOccurrence.done.update_all(completed_by_id: user.id)
    sign_in

    get history_path

    page = response.parsed_body
    expect(lines(page)).to eq([ "Arrosage · 2 plantes L Fait hier par toi", "Nettoyer le filtre Jamais fait" ])
    hidden = page.css("ul#history > li[data-search-only]")
    expect(hidden.map { |line| line["data-search-text"] })
      .to eq([ "arrosage arroser petunia", "arrosage arroser basilic" ])
    expect(hidden.first.at_css("a")["href"]).to eq(plant_path(Plant.find_by!(name: "Pétunia")))
    expect(page.at_css("li[data-search-text^='nettoyer']")["data-search-text"])
      .to eq("nettoyer le filtre devisser le capot.")
  end

  it "shows a guest only what is opened to them, and tells one with nothing why" do
    ficus = create(:plant, household:, name: "Ficus")
    pool = create(:equipment, household:, name: "Piscine")
    passage(task("Tailler le ficus", subject: ficus), "2026-12-01")
    passage(task("Mesurer le pH", subject: pool), "2026-12-01")
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}" ] })
    nobody = create(:household_member, household:, role: :guest)
    sign_in(guest.user)

    get history_path

    expect(lines(response.parsed_body).map { |line| line[/\A\D+?(?= Ficus| L| T)/] }).to eq([ "Tailler le ficus" ])

    sign_in(nobody.user)
    get history_path

    expect(response.parsed_body.at_css("#guest-nothing").text.squish).to include("Rien ne t'est encore confié")
  end
end
