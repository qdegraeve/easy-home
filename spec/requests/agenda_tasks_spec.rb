require "rails_helper"

RSpec.describe "Agenda, tasks view", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.first }

  def task(title, subject: nil, due_on: "2026-11-20", **attributes)
    created = create(:task, household:, subject:, title:, template_key: nil, recurrence_type: "once",
                            recurrence_config: { "due_on" => due_on }, **attributes)
    created.occurrences.create!(due_at: Date.parse(due_on).in_time_zone) unless created.on_demand?
    created
  end

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def group_titles(page)
    page.css("main section h2").map { |heading| heading.text.squish }
  end

  def rows(page, key)
    page.css("section[aria-labelledby='group-#{key}'] li").map { |row| row.text.squish }
  end

  it "redirects a visitor to the sign in form" do
    get agenda_tasks_path

    expect(response).to redirect_to(new_session_path)
  end

  it "groups every task to do by subject: the house, each equipment by name, then the plants" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    dishwasher = create(:equipment, household:, name: "Lave-vaisselle")
    task("Changer les draps", due_on: "2026-11-19")
    task("Sortir la poubelle jaune", due_on: "2026-11-18")
    task("Mesurer le pH", subject: pool)
    task("Remettre du sel", subject: dishwasher, recurrence_type: "on_demand", recurrence_config: {})
    task("Nettoyer le filtre", subject: dishwasher, due_on: "2026-11-25")
    lemon = create(:plant, :watered, household:, name: "Citronnier")
    create(:plant, :watered, household:, name: "Ficus", last_watered_at: 4.days.ago.beginning_of_day)
    task("Engrais", subject: lemon, due_on: "2026-12-19")
    sign_in

    get agenda_tasks_path

    page = response.parsed_body
    expect(page.at_css("h1").text).to eq("Tâches")
    expect(page.text).to include("8 tâches")
    expect(group_titles(page)).to eq([ "La maison · 2", "Lave-vaisselle · 2", "Piscine · 1", "Plantes · 3" ])
    expect(rows(page, "house").map { |row| row[/\A\D+?(?= Une fois)/] })
      .to eq([ "Sortir la poubelle jaune", "Changer les draps" ])
    # Soonest first, the tasks done when needed last.
    expect(rows(page, "equipment-#{dishwasher.id}").first).to start_with("Nettoyer le filtre Une fois")
    expect(rows(page, "equipment-#{dishwasher.id}").last).to include("Remettre du sel", "Quand il le faut")
    expect(rows(page, "plants")).to eq([ "Arrosage · 2 plantes chacune son rythme · 1 à arroser",
                                         "Engrais Citronnier · Une fois · dans 31 j" ])
    expect(page.at_css("nav[aria-label='Vues de l\\'agenda'] a[aria-current=page]").text).to eq("Tâches")
  end

  it "leaves out what is done, stopped, or of an archived plant" do
    done = task("Changer l'ampoule")
    Tasks::Complete.new.call(occurrence: done.pending_occurrence, user:)
    task("Vider la gouttière", active: false)
    ficus = create(:plant, :watered, household:, name: "Ficus")
    Plants::Archive.new.call(plant: ficus)
    sign_in

    get agenda_tasks_path

    page = response.parsed_body
    expect(page.text).to include("Aucune tâche")
    expect(page.text).not_to include("Changer l'ampoule", "Vider la gouttière", "Arrosage")
    expect(page.at_css("#task-filters")).to be_nil
  end

  it "filters one subject with its pill, and adds a task to it" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    task("Sortir la poubelle jaune")
    task("Mesurer le pH", subject: pool)
    sign_in

    get agenda_tasks_path(filter: "equipment-#{pool.id}")

    page = response.parsed_body
    expect(page.css("#task-filters a").map { |pill| pill.text.squish }).to eq([ "Toutes", "La maison", "Piscine" ])
    expect(page.at_css("#task-filters a[aria-current=page]").text.squish).to eq("Piscine")
    expect(group_titles(page)).to eq([ "Piscine · 1" ])
    expect(page.at_css("main a[href='#{new_equipment_task_path(pool)}']").text).to eq("Ajouter une tâche")
  end

  it "filters the house, then the plants, where a task is added from a plant's page" do
    task("Sortir la poubelle jaune")
    create(:plant, :watered, household:, name: "Ficus")
    sign_in

    get agenda_tasks_path(filter: "house")

    expect(group_titles(response.parsed_body)).to eq([ "La maison · 1" ])
    expect(response.parsed_body.at_css("main a[href='#{new_task_path}']")).to be_present

    get agenda_tasks_path(filter: "plants")

    expect(group_titles(response.parsed_body)).to eq([ "Plantes · 1" ])
    expect(response.parsed_body.text).not_to include("Ajouter une tâche")
  end

  it "sorts equipment names whatever their accents and case" do
    %w[volet Évier Douche].each { |name| task("Nettoyer", subject: create(:equipment, household:, name:)) }
    sign_in

    get agenda_tasks_path

    expect(group_titles(response.parsed_body)).to eq([ "Douche · 1", "Évier · 1", "volet · 1" ])
  end

  it "tells a guest with nothing opened why the page is empty" do
    task("Sortir la poubelle jaune")
    guest = create(:household_member, household:, role: :guest)
    sign_in(guest.user)

    get agenda_tasks_path

    expect(response.parsed_body.at_css("#guest-period").text.squish).to start_with("Rien ne t'est encore confié")
    expect(response.parsed_body.text).not_to include("Ajoute une tâche")
  end

  it "shows every group for an unknown filter" do
    task("Sortir la poubelle jaune")
    sign_in

    get agenda_tasks_path(filter: "equipment-0")

    expect(group_titles(response.parsed_body)).to eq([ "La maison · 1" ])
    expect(response.parsed_body.at_css("main a[href='#{new_task_path}']")).to be_present
  end

  it "shows a guest only what is opened to them, without the add button" do
    ficus = create(:plant, :watered, household:, name: "Ficus")
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    task("Mesurer le pH", subject: pool)
    task("Sortir la poubelle jaune")
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}" ] })
    sign_in(guest.user)

    get agenda_tasks_path

    page = response.parsed_body
    expect(group_titles(page)).to eq([ "Plantes · 1" ])
    expect(page.text).not_to include("Mesurer le pH", "Sortir la poubelle jaune")
    expect(page.text).not_to include("Ajouter une tâche")
  end
end
