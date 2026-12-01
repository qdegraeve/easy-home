require "rails_helper"

RSpec.describe "Home", type: :request do
  describe "GET /" do
    it "redirects a visitor to the sign in form" do
      get root_path

      expect(response).to redirect_to(new_session_path)
    end

    it "proposes to add something to a new household, without speaking of plants" do
      user = create(:user, :with_household)
      post session_path, params: { email: user.email, password: "passwordpassword" }

      get root_path

      text = response.parsed_body.text.squish
      expect(text).to include("Rien de prévu pour l'instant")
      expect(text).not_to match(/plante/i)
      expect(response.parsed_body.at_css("main a[href='#{new_house_item_path}']")).to be_present
    end

    it "renders the household page for a signed in user" do
      user = create(:user, :with_household)
      post session_path, params: { email: user.email, password: "passwordpassword" }

      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Maison de test", "Aujourd&#39;hui", "Réglages")
    end

    it "sends a user without household to the household form" do
      user = create(:user)
      post session_path, params: { email: user.email, password: "passwordpassword" }

      get root_path

      expect(response).to redirect_to(new_household_path)
    end

    it "shows the first household by name when none is selected" do
      user = create(:user)
      create(:household_member, user:, household: create(:household, name: "Zébu"))
      create(:household_member, user:, household: create(:household, name: "Appartement"))
      post session_path, params: { email: user.email, password: "passwordpassword" }

      get root_path

      expect(response.body).to include("Appartement")
    end
  end

  describe "GET / with nothing to do today" do
    include ActiveSupport::Testing::TimeHelpers

    around { |example| travel_to(Time.zone.parse("2026-11-16 18:30")) { example.run } }

    let(:user) { create(:user, :with_household) }

    before { post session_path, params: { email: user.email, password: "passwordpassword" } }

    it "says so, with the next task when none comes in the next week" do
      create(
        :plant,
        :watered,
        household: user.households.sole,
        name: "Cactus",
        interval_days: 14,
        last_watered_at: Time.zone.parse("2026-11-10 08:00")
      )

      get root_path

      text = response.parsed_body.text.squish
      expect(text).to include(
        "Rien à faire aujourd'hui.",
        "Tout est à jour dans la maison.",
        "Prochaine tâche : Arroser Cactus, dans 8 j"
      )
    end

    it "says nothing is left, and shows once below what was done today" do
      plant = create(
        :plant,
        :watered,
        household: user.households.sole,
        interval_days: 3,
        last_watered_at: Time.zone.parse("2026-11-13 08:00")
      )
      Tasks::Complete.new.call(occurrence: plant.watering_task.pending_occurrence, user:)

      get root_path

      text = response.parsed_body.text.squish
      expect(text).to include("Rien à faire aujourd'hui.", "Tout est à jour dans la maison.", "Fait aujourd'hui · 1")
      expect(text).not_to include("Bravo")
    end
  end

  describe "GET / done today" do
    include ActiveSupport::Testing::TimeHelpers

    around { |example| travel_to(Time.zone.parse("2026-11-16 18:30")) { example.run } }

    it "lists what the household did today, with who did it, and nothing from another day or household" do
      user = create(:user, :with_household)
      household = user.households.sole
      sam = create(:household_member, household:, user: create(:user, email: "sam@example.com")).user
      done = lambda do |name, by:, at:, home: household|
        task = create(:task, household: home, subject: create(:plant, household: home, name:))
        at = Time.zone.parse(at)
        task.occurrences.create!(due_at: at.beginning_of_day, status: :done, completed_at: at, completed_by: by)
      end
      done.call("Basilic", by: sam, at: "2026-11-16 08:00")
      done.call("Citronnier", by: user, at: "2026-11-16 09:15")
      done.call("Menthe", by: user, at: "2026-11-15 09:00")
      done.call("Voisin", by: user, at: "2026-11-16 09:00", home: create(:household))
      post session_path, params: { email: user.email, password: "passwordpassword" }

      get root_path

      section = response.parsed_body.at_css("section[aria-labelledby=done-today]").text.squish
      expect(section).to include("Fait aujourd'hui · 2", "Citronnier U Arrosé · par toi · 9 h 15",
                                 "Basilic S Arrosé · par Sam · 8 h 00")
      expect(section).not_to include("Menthe", "Voisin")
    end
  end

  describe "GET / after rain" do
    include ActiveSupport::Testing::TimeHelpers

    let(:user) { create(:user, :with_household) }
    let(:household) { user.households.sole.tap { |home| home.update!(latitude: -20.9, longitude: 55.45) } }

    def rain(millimeters, at:)
      travel_to(Time.zone.parse(at)) do
        Weather.rain.result = millimeters
        Plants::RecordRain.new.call(household:)
      end
    end

    before do
      garden = create(:location, :rainy, household:)
      %w[Citronnier Basilic].each do |name|
        create(:plant, :watered, household:, name:, location: garden,
                                 last_watered_at: Time.zone.parse("2026-11-13 08:00"))
      end
      post session_path, params: { email: user.email, password: "passwordpassword" }
    end

    it "says the next day that a shower postponed the waterings of the plants it names, then no more" do
      rain(6.4, at: "2026-11-16 22:00")

      travel_to(Time.zone.parse("2026-11-17 07:00")) { get root_path }
      expect(response.parsed_body.text.squish)
        .to include("Petite pluie hier : arrosage reporté pour Basilic et Citronnier.")

      travel_to(Time.zone.parse("2026-11-18 07:00")) { get root_path }
      expect(response.body).not_to include("Petite pluie")
    end

    it "says it the same evening, after the job" do
      rain(14, at: "2026-11-16 22:00")

      travel_to(Time.zone.parse("2026-11-16 22:30")) { get root_path }

      expect(response.parsed_body.text.squish)
        .to include("Pluie aujourd'hui : elle compte comme un arrosage pour Basilic et Citronnier.")
    end

    it "says nothing for a drizzle" do
      rain(1, at: "2026-11-16 22:00")

      travel_to(Time.zone.parse("2026-11-17 07:00")) { get root_path }

      expect(response.body).not_to include("Pluie", "Petite pluie")
    end

    it "names only the plants of this household watered by the rain" do
      first = household.plants.find_by!(name: "Basilic")
      travel_to(Time.zone.parse("2026-11-16 09:00")) do
        Tasks::Complete.new.call(occurrence: first.watering_task.pending_occurrence, user:)
      end
      other = create(:household, :located)
      create(:household_member, household: other, user:)
      create(:plant, :watered, household: other, location: create(:location, :rainy, household: other),
                               last_watered_at: Time.zone.parse("2026-11-13 08:00"))
      travel_to(Time.zone.parse("2026-11-16 22:00")) do
        Weather.rain.result = 30
        expect(Plants::RecordRain.new.call(household: other)).to be_success
      end

      rain(14, at: "2026-11-16 22:00")
      travel_to(Time.zone.parse("2026-11-17 07:00")) { get root_path }

      expect(TaskOccurrence.by_rain.done.count).to eq(2)
      expect(response.parsed_body.text.squish).to include("Pluie hier : elle compte comme un arrosage pour Citronnier.")
    end
  end

  describe "GET / the agenda, week view" do
    include ActiveSupport::Testing::TimeHelpers

    # Wednesday November 18th 2026: the week runs from Monday 16th to Sunday 22nd.
    around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

    let(:user) { create(:user, :with_household, name: "Léa") }
    let(:household) { user.households.sole }

    def task(title, due_on, **occurrence)
      task = create(:task, household:, title:, template_key: nil, recurrence_type: "once",
                           recurrence_config: { "due_on" => due_on })
      task.occurrences.create!(due_at: Date.parse(due_on).in_time_zone, **occurrence)
    end

    def week_days(page)
      page.css("ol[aria-labelledby=week-title] a")
    end

    before do
      task("Sortir la poubelle", "2026-11-17", status: :done, completed_by: user,
                                               completed_at: Time.zone.parse("2026-11-17 19:00"))
      task("Mesurer le pH", "2026-11-16")
      task("Purger les radiateurs", "2026-11-14")
      task("Changer les draps", "2026-11-18")
      task("Nettoyer le skimmer", "2026-11-21")
      post session_path, params: { email: user.email, password: "passwordpassword" }
    end

    it "says hello and how much is left today, then today only, with what is late behind a red badge" do
      get root_path

      page = response.parsed_body
      expect(page.at_css("h1").text).to eq("Agenda")
      expect(page.text.squish).to include("18 novembre 2026 Bonjour Léa. 1 chose à faire aujourd'hui.")
      expect(page.css("main section h2").map { |heading| heading.text.squish }).to eq([ "Aujourd'hui · 1" ])
      expect(page.at_css("#late-badge").text.squish).to eq("2 en retard")
      expect(page.at_css("#late-badge")["href"]).to eq(agenda_late_path)
      expect(page.text).not_to include("Mesurer le pH", "Nettoyer le skimmer")
      expect(page.at_css("nav[aria-label=\"Vues de l'agenda\"] a[aria-current=page]").text).to eq("Semaine")
    end

    it "shows the week, each day opening itself, today marked, late in red, done checked, dots ahead" do
      get root_path

      page = response.parsed_body
      expect(page.at_css("#week-title").text.squish).to eq("Du 16 nov. au 22 nov.")
      days = week_days(page)
      expect(days.map { |day| day["href"] }).to eq((16..22).map { |day| agenda_day_path("2026-11-#{day}") })
      expect(days[2]["aria-current"]).to eq("date")
      expect(days.map { |day| day["aria-label"] }.first(3)).to eq([
        "lundi 16 novembre, en retard ou non fait, à ne pas rater", "mardi 17 novembre, tout fait",
        "mercredi 18 novembre, 1 chose prévue"
      ])
      expect(days[0].at_css(".ring-alert")).to be_present
      expect(days[5].at_css(".bg-waste")).to be_present
    end

    it "goes from week to week, today staying under it" do
      get root_path(week: "2026-11-25")

      page = response.parsed_body
      expect(page.at_css("#week-title").text.squish).to eq("Du 23 nov. au 29 nov.")
      expect(page.at_css("a[aria-label='Semaine précédente']")["href"]).to eq(root_path(week: "2026-11-16"))
      expect(page.at_css("section[aria-labelledby=due-today]").text).to include("Changer les draps")

      get root_path(week: "nope")

      expect(response.parsed_body.at_css("#week-title").text.squish).to eq("Du 16 nov. au 22 nov.")
    end
  end

  describe "GET / the agenda, with only the past to show" do
    include ActiveSupport::Testing::TimeHelpers

    around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

    let(:user) { create(:user, :with_household) }
    let(:household) { user.households.sole }

    before { post session_path, params: { email: user.email, password: "passwordpassword" } }

    it "shows the week with yesterday done, opening it" do
      task = create(:task, household:, title: "Purger les radiateurs", template_key: nil, recurrence_type: "once",
                           recurrence_config: { "due_on" => "2026-11-17" })
      task.occurrences.create!(due_at: Date.new(2026, 11, 17).in_time_zone, status: :done, completed_by: user,
                               completed_at: Time.zone.parse("2026-11-17 18:00"))

      get root_path

      yesterday = response.parsed_body.at_css("a#day-2026-11-17")
      expect(yesterday["aria-label"]).to eq("mardi 17 novembre, tout fait")
      expect(yesterday["href"]).to eq(agenda_day_path("2026-11-17"))
    end

    it "shows no week and no badge when there is nothing at all" do
      get root_path

      expect(response.parsed_body.at_css("ol[aria-labelledby=week-title]")).to be_nil
      expect(response.parsed_body.at_css("#late-badge")).to be_nil
      expect(response.parsed_body.text.squish).to include("Rien de prévu pour l'instant")
    end
  end

  describe "GET / the agenda of a guest" do
    include ActiveSupport::Testing::TimeHelpers

    around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

    it "shows only what is opened to them: today, done, late and the marks of the week" do
      household = create(:household)
      ficus = create(:plant, household:, name: "Ficus")
      pool = create(:equipment, household:, name: "Piscine")
      guest = create(:household_member, household:, role: :guest)
      Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}" ] })
      [ [ ficus, "Tailler le ficus" ], [ pool, "Mesurer le pH" ] ].each do |subject, title|
        task = create(:task, household:, subject:, title:, template_key: nil, recurrence_type: "once",
                             recurrence_config: { "due_on" => "2026-11-18" })
        task.occurrences.create!(due_at: Date.new(2026, 11, 17).in_time_zone, status: :done,
                                 completed_at: Time.zone.parse("2026-11-17 18:00"))
        task.occurrences.create!(due_at: Date.new(2026, 11, 18).in_time_zone)
      end
      late = create(:task, household:, subject: pool, title: "Brosser", template_key: nil, recurrence_type: "once",
                           recurrence_config: { "due_on" => "2026-11-16" })
      late.occurrences.create!(due_at: Date.new(2026, 11, 16).in_time_zone)
      post session_path, params: { email: guest.user.email, password: "passwordpassword" }

      get root_path

      page = response.parsed_body
      expect(page.text).to include("Tailler le ficus")
      expect(page.text).not_to include("Mesurer le pH", "Brosser")
      expect(page.at_css("#late-badge")).to be_nil
      marks = page.css("ol[aria-labelledby=week-title] a").map { |day| day["aria-label"].split(", ", 2)[1] }
      expect(marks.first(3)).to eq([ nil, "tout fait", "1 chose prévue" ])
    end
  end
end
