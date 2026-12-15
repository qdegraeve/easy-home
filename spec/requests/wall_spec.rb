require "rails_helper"

# The wall, the first page: a poster per section.
RSpec.describe "Wall", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }
  let(:user) { create(:household_member, household:, role: :member).user }

  around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def add_task(title, due_on, **attributes)
    task = create(:task, household:, title:, template_key: nil, recurrence_type: "once",
                         recurrence_config: { "due_on" => due_on }, **attributes)
    task.occurrences.create!(due_at: Date.parse(due_on).in_time_zone)
  end

  def wall
    get root_path
    response.parsed_body.at_css("#wall")
  end

  def poster(name)
    wall.css("section").find { |section| section.at_css("a[aria-label=\"#{name}\"]") }
  end

  it "sends a visitor to the sign in form, and a user without household to the form of theirs" do
    get root_path
    expect(response).to redirect_to(new_session_path)

    sign_in(create(:user))
    get root_path
    expect(response).to redirect_to(new_household_path)
  end

  it "has a poster per section, leading to it, and nothing else around" do
    sign_in

    links = wall.css("a[aria-label]").map { |link| [ link["aria-label"], link["href"] ] }
    expect(links).to eq([
      [ "Ajouter", new_house_item_path ], [ "Aujourd'hui", today_path ], [ "Agenda", agenda_path ],
      [ "Plantes", plants_path ], [ "Maison", house_tasks_path ], [ "Cuisine", recipes_path ],
      [ "Équipements", equipment_index_path ], [ "Infos", household_infos_path ], [ "Courses", shopping_items_path ],
      [ "Adresses", contacts_path ], [ "Réglages", settings_path ]
    ])
    expect(response.parsed_body.css("nav, header")).to be_empty
  end

  it "shows what to do first, the late one before today's, how many are left, and does it" do
    add_task("Changer les draps", "2026-11-18")
    late = add_task("Purger les radiateurs", "2026-11-16")
    sign_in

    today = poster("Aujourd'hui")
    expect(today.text.squish).to include("prévu il y a 2 j", "Purger les radiateurs", "Encore 1 à faire")
    form = today.at_css("form[action='#{task_occurrence_completion_path(late)}']")
    expect(form.at_css("button")["aria-label"]).to eq("C'est fait : Purger les radiateurs")

    post form["action"], headers: { "Referer" => root_url }
    expect(response).to redirect_to(root_url)
    expect(poster("Aujourd'hui").text.squish).to include("Changer les draps", "C'est la dernière")
  end

  it "draws what to do today in the yellow of Aujourd'hui, whatever its title" do
    add_task("Payer la taxe foncière", "2026-11-18")
    sign_in

    expect(poster("Aujourd'hui")["data-ink"]).to eq("yellow")
  end

  it "waters the plants of the day in one tap" do
    due = { interval_days: 3, last_watered_at: 3.days.ago }
    [ "Basilic", "Menthe" ].each { |name| create(:plant, :watered, household:, name:, **due) }
    sign_in

    expect(poster("Plantes").text.squish).to include("2 plantes ont soif")
    today = poster("Aujourd'hui")
    expect(today.text.squish).to include("Arroser 2 plantes")
    form = today.at_css("form[action='#{task_occurrences_batch_completion_path}']")
    expect(form.css("input[name='occurrence_ids[]']").map { |input| input["value"].to_i })
      .to match_array(TaskOccurrence.pending.ids)

    # Back on the wall, where it was done.
    fields = form.css("input[type=hidden]").each_with_object(Hash.new { |hash, key| hash[key] = [] }) do |input, params|
      params[input["name"].delete_suffix("[]")] << input["value"]
    end
    post form["action"], params: { occurrence_ids: fields["occurrence_ids"], return_to: fields["return_to"].first }
    expect(response).to redirect_to(root_path)
  end

  it "says when nothing is left, tomorrow's tasks, the next of the house and what to buy" do
    add_task("Sortir la poubelle", "2026-11-19")
    [ "Lait", "Pain", "Œufs", "Riz" ].each { |name| create(:shopping_item, household:, name:) }
    sign_in

    expect(poster("Aujourd'hui").text.squish).to include("Plus rien à faire")
    expect(poster("Agenda").text.squish).to include("18", "Une chose demain")
    expect(poster("Maison").text.squish).to include("Sortir la poubelle, demain")
    expect(poster("Courses").text.squish).to include("Riz", "Œufs", "Pain", "et un autre article")
  end

  it "names a late equipment" do
    add_task("Filtre", "2026-11-10", subject: create(:equipment, household:, name: "Piscine"))
    sign_in

    expect(poster("Équipements").text.squish).to eq("Équipements Piscine")
  end

  it "shows a guest only what is opened to them, and a read-only one no C'est fait" do
    add_task("Changer les draps", "2026-11-18")
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(
      member: guest,
      params: { subjects: [ "Household:#{household.id}" ], read_only: "1" }
    )
    sign_in(guest.user)

    links = wall.css("a[aria-label]").map { |link| link["aria-label"] }
    expect(links).not_to include("Courses", "Infos", "Ajouter")
    expect(wall.text.squish).to include("Changer les draps")
    expect(wall.css("form")).to be_empty
  end

  it "shows a guest Plantes and Équipements only when something in them is opened to them" do
    create(:equipment, household:, name: "Piscine")
    plant = create(:plant, :watered, household:, name: "Ficus")
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{plant.id}" ] })
    sign_in(guest.user)

    links = wall.css("a[aria-label]").map { |link| link["aria-label"] }
    expect(links).to include("Plantes")
    expect(links).not_to include("Équipements")

    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Equipment:all" ] })
    links = wall.css("a[aria-label]").map { |link| link["aria-label"] }
    expect(links).to include("Équipements")
    expect(links).not_to include("Plantes")

    sign_in(user)
    expect(wall.css("a[aria-label]").map { |link| link["aria-label"] }).to include("Plantes", "Équipements")
  end

  it "shows nothing of another household" do
    other = create(:household)
    [ "2026-11-18", "2026-11-19" ].each do |date|
      task = create(:task, household: other, title: "Tondre", template_key: nil)
      task.occurrences.create!(due_at: Date.parse(date).in_time_zone)
    end
    create(:shopping_item, household: other, name: "Lait")
    sign_in

    expect(wall.text.squish).to include("Plus rien à faire", "Rien demain", "Rien à acheter")
    expect(wall.text).not_to match(/Tondre|Lait/)
  end
end
