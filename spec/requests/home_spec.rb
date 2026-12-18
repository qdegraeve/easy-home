require "rails_helper"

RSpec.describe "Home", type: :request do
  describe "GET /today?household=" do
    let(:user) { create(:user) }
    let!(:first_household) { create(:household_member, user:, household: create(:household, name: "Appartement")).household }
    let!(:second_household) { create(:household_member, user:, household: create(:household, name: "Zébu")).household }

    before { post session_path, params: { email: user.email, password: "passwordpassword" } }

    it "switches to a household of the user, as the digest asks, then drops the parameter from the address" do
      get today_path(household: second_household.id)
      expect(response).to redirect_to(today_path)

      get today_path

      expect(response.body).to include("Zébu")
    end

    it "ignores a household out of the user's scope" do
      get today_path(household: create(:household, name: "Étranger").id)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Appartement")
      expect(response.body).not_to include("Étranger")
    end

    it "does not switch on a prefetch request" do
      get today_path(household: second_household.id), headers: { "X-Sec-Purpose" => "prefetch" }
      get today_path

      expect(response.body).to include("Appartement")
      expect(response.body).not_to include("Zébu")
    end
  end

  describe "GET /today" do
    it "redirects a visitor to the sign in form" do
      get today_path

      expect(response).to redirect_to(new_session_path)
    end

    it "proposes to add something to a new household, without speaking of plants" do
      user = create(:user, :with_household)
      post session_path, params: { email: user.email, password: "passwordpassword" }

      get today_path

      text = response.parsed_body.text.squish
      expect(text).to include("Rien de prévu pour l'instant")
      expect(response.parsed_body.at_css("main").text).not_to match(/plante/i)
      expect(response.parsed_body.at_css("main a[href='#{new_house_item_path}']")).to be_present
    end

    it "renders the household page for a signed in user" do
      user = create(:user, :with_household)
      post session_path, params: { email: user.email, password: "passwordpassword" }

      get today_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Aujourd&#39;hui", "Réglages")
    end

    it "names the household of whom has several" do
      user = create(:user, :with_household)
      post session_path, params: { email: user.email, password: "passwordpassword" }
      get today_path
      expect(response.parsed_body.at_css("main a[href='#{households_path}']")).to be_nil

      create(:household_member, user:, household: create(:household, name: "Appartement"))
      get today_path
      expect(response.parsed_body.at_css("main a[href='#{households_path}']").text).to eq("Appartement")
    end

    it "sends a user without household to the household form" do
      user = create(:user)
      post session_path, params: { email: user.email, password: "passwordpassword" }

      get today_path

      expect(response).to redirect_to(new_household_path)
    end
  end

  describe "GET /today with nothing to do today" do
    include ActiveSupport::Testing::TimeHelpers

    around { |example| travel_to(Time.zone.parse("2026-11-16 18:30")) { example.run } }

    let(:user) { create(:user, :with_household) }

    before { post session_path, params: { email: user.email, password: "passwordpassword" } }

    it "draws what to do today in the yellow of Aujourd'hui, whatever its title" do
      task = create(:task, household: user.households.sole, title: "Payer la taxe foncière", template_key: nil,
                           recurrence_type: "once", recurrence_config: { "due_on" => "2026-11-16" })
      task.occurrences.create!(due_at: Time.zone.parse("2026-11-16 00:00"))

      get today_path

      expect(response.parsed_body.at_css("li[id^='today-'] [data-ink]")["data-ink"]).to eq("yellow")
    end

    it "says so, with the next task when none comes in the next week" do
      create(
        :plant,
        :watered,
        household: user.households.sole,
        name: "Cactus",
        interval_days: 14,
        last_watered_at: Time.zone.parse("2026-11-10 08:00")
      )

      get today_path

      text = response.parsed_body.text.squish
      expect(text).to include("Rien à faire aujourd'hui.", "Prochaine tâche : Arroser Cactus, dans 8 j")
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

      get today_path

      text = response.parsed_body.text.squish
      expect(text).to include("Rien à faire aujourd'hui.", "Fait aujourd'hui · 1")
      expect(text).not_to include("Bravo")
    end
  end

  describe "GET /today done today" do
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

      get today_path

      section = response.parsed_body.at_css("section[aria-labelledby=done-today]").text.squish
      expect(section).to include("Fait aujourd'hui · 2", "Citronnier U Arrosé · par toi · 9 h 15",
                                 "Basilic S Arrosé · par Sam · 8 h 00")
      expect(section).not_to include("Menthe", "Voisin")
    end
  end

  describe "GET /today after rain" do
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

      travel_to(Time.zone.parse("2026-11-17 07:00")) { get today_path }
      expect(response.parsed_body.text.squish)
        .to include("Petite pluie hier : arrosage reporté pour Basilic et Citronnier.")

      travel_to(Time.zone.parse("2026-11-18 07:00")) { get today_path }
      expect(response.body).not_to include("Petite pluie")
    end

    it "says it the same evening, after the job" do
      rain(14, at: "2026-11-16 22:00")

      travel_to(Time.zone.parse("2026-11-16 22:30")) { get today_path }

      expect(response.parsed_body.text.squish)
        .to include("Pluie aujourd'hui : elle compte comme un arrosage pour Basilic et Citronnier.")
    end

    it "says nothing for a drizzle" do
      rain(1, at: "2026-11-16 22:00")

      travel_to(Time.zone.parse("2026-11-17 07:00")) { get today_path }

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
      travel_to(Time.zone.parse("2026-11-17 07:00")) { get today_path }

      expect(TaskOccurrence.by_rain.done.count).to eq(2)
      expect(response.parsed_body.text.squish).to include("Pluie hier : elle compte comme un arrosage pour Citronnier.")
    end
  end

  describe "GET /today today, apart from the agenda" do
    include ActiveSupport::Testing::TimeHelpers

    # Wednesday November 18th 2026.
    around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

    let(:user) { create(:user, :with_household, name: "Léa") }
    let(:household) { user.households.sole }

    def task(title, due_on, **occurrence)
      task = create(:task, household:, title:, template_key: nil, recurrence_type: "once",
                           recurrence_config: { "due_on" => due_on })
      task.occurrences.create!(due_at: Date.parse(due_on).in_time_zone, **occurrence)
    end

    def sign_in(as = user)
      post session_path, params: { email: as.email, password: "passwordpassword" }
    end

    it "says hello and how much is left today, then what is late and today, lit in the sections" do
      task("Mesurer le pH", "2026-11-16")
      task("Purger les radiateurs", "2026-11-14")
      task("Changer les draps", "2026-11-18")
      task("Nettoyer le skimmer", "2026-11-21")
      sign_in

      get today_path

      page = response.parsed_body
      expect(page.at_css("h1").text).to eq("Aujourd'hui")
      expect(page.text.squish).to include("18 novembre 2026 · Bonjour Léa.")
      expect(page.css("main section h2").map { |heading| heading.text.squish })
        .to eq([ "En retard · 2", "Aujourd'hui · 1", "Les prochains jours" ])
      expect(page.css("section[aria-labelledby=late] li").map { |row| row.text.squish[/\A\D+?(?= prévu)/] })
        .to eq([ "Purger les radiateurs", "Mesurer le pH" ])
      expect(page.at_css("#late-badge")).to be_nil
      # A task to come is only among the next days (a computer), never in the lists of today.
      expect(page.css("section[aria-labelledby=late], section[aria-labelledby=due-today]").text)
        .not_to include("Nettoyer le skimmer")
      # The week and the views of the agenda are in the agenda, a tab of its own.
      expect(page.at_css("nav[aria-label=\"Vues de l'agenda\"]")).to be_nil
      expect(page.css("nav[aria-label=Sections] a[aria-current=page]").map { |link| link.text.squish })
        .to eq([ "Aujourd'hui" ])
      views = page.css("nav[aria-label='Vues des tâches'] a")
      expect(views.map { |view| [ view.text, view["href"], view["aria-current"], view["data-turbo-action"] ] })
        .to eq([ [ "Aujourd'hui", today_path, "page", "replace" ], [ "Historique", history_path, nil, "replace" ] ])
    end

    it "opens with a poster for each thing to do, what is late first, done, postponed or opened from it" do
      late = task("Mesurer le pH", "2026-11-16")
      draps = task("Changer les draps", "2026-11-18")
      sign_in

      get today_path

      posters = response.parsed_body.css("ul[aria-label=\"À faire aujourd'hui\"] > li")
      expect(posters.map { |poster| poster["id"] })
        .to eq([ late, draps ].map { |occurrence| "today-#{occurrence.id}" })
      expect(posters.first.css("button, a").map { |action| action["aria-label"] })
        .to eq([ "C'est fait", "Autres jours", "Fait hier", "Fait un autre jour", "Reporter", "Détails" ]
          .map { |action| "#{action} : Mesurer le pH" })
    end

    it "says nothing more is due today, under what is late, which alone has a poster" do
      late = task("Mesurer le pH", "2026-11-16")
      sign_in

      get today_path

      page = response.parsed_body
      expect(page.css("ul[aria-label=\"À faire aujourd'hui\"] > li").map { |poster| poster["id"] })
        .to eq([ "today-#{late.id}" ])
      expect(page.css("main section h2").map { |heading| heading.text.squish })
        .to start_with("En retard · 1", "Rien à faire aujourd'hui.")
    end

    it "shows a guest the posters of what is opened to them only" do
      task("Changer les draps", "2026-11-18")
      ficus = create(:plant, :watered, household:, name: "Ficus", interval_days: 1, last_watered_at: 1.day.ago)
      guest = create(:household_member, household:, role: :guest)
      Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}" ] })
      sign_in(guest.user)

      get today_path

      posters = response.parsed_body.css("ul[aria-label=\"À faire aujourd'hui\"] > li")
      expect(posters.map { |poster| poster["id"] }).to eq([ "today-waterings-due" ])
      expect(posters.text).to include("Arroser Ficus")
    end

    it "gives a read-only guest the details of a poster, and nothing to do it" do
      draps = task("Changer les draps", "2026-11-18")
      reader = create(:household_member, household:, role: :guest, guest_read_only: true,
                                         guest_full_access: true)
      post session_path, params: { email: reader.user.email, password: "passwordpassword" }

      get today_path

      poster = response.parsed_body.at_css("#today-#{draps.id}")
      expect(poster.css("button")).to be_empty
      expect(poster.css("a").map { |link| link["aria-label"] }).to eq([ "Détails : Changer les draps" ])
    end

    it "shows the next 5 days beside the list, each with its tasks and opening itself, never in the Android app" do
      task("Nettoyer le skimmer", "2026-11-21")
      task("Changer les draps", "2026-11-24")
      task("Purger les radiateurs", "2026-11-25")
      sign_in

      get today_path

      days = response.parsed_body.css("section[aria-labelledby=next-days] li a")
      expect(days.map { |day| day.text.squish }).to eq(
        [ "jeu 19 Rien de prévu", "ven 20 Rien de prévu", "sam 21 Nettoyer le skimmer", "dim 22 Rien de prévu",
          "lun 23 Rien de prévu" ]
      )
      expect(days[2]["href"]).to eq(agenda_day_path("2026-11-21"))
      expect(days[2]["data-turbo-frame"]).to eq("modal")
      expect(days[2]["aria-label"]).to eq("samedi 21 novembre, 1 chose prévue")

      get today_path, headers: { "User-Agent" => "Hotwire Native Android; Turbo Native Android" }

      expect(response.parsed_body.at_css("section[aria-labelledby=next-days]")).to be_nil
    end

    it "replaces today by the history, and the other way round" do
      sign_in

      get today_path

      views = response.parsed_body.css("nav[aria-label='Vues des tâches'] a")
      expect(views.map { |view| view["data-turbo-action"] }).to eq([ "replace", "replace" ])
    end

    it "lists the tasks done when needed last, with their Fait and their last time" do
      salt = create(:task, household:, title: "Remettre du sel", template_key: nil, recurrence_type: "on_demand",
                           recurrence_config: {})
      salt.occurrences.create!(due_at: Date.new(2026, 11, 10).in_time_zone, status: :done, completed_by: user,
                               completed_at: Time.zone.parse("2026-11-10 18:00"))
      create(:task, household:, title: "Ancien", template_key: nil, recurrence_type: "on_demand",
                    recurrence_config: {}, active: false)
      sign_in

      get today_path

      section = response.parsed_body.at_css("section[aria-labelledby=on-demand]")
      expect(section.at_css("h2").text.squish).to eq("Quand il le faut")
      menus = section.css("[popover]").map { |menu| menu.remove.text.squish }
      expect(section.css("li").map { |row| row.text.squish })
        .to eq([ "Remettre du sel Quand il le faut · dernière fois : mar 10 nov." ])
      expect(section.at_css("button[aria-label='Marquer comme fait : Remettre du sel']")).to be_present
      expect(menus).to eq([ "Fait hier Un autre jour…" ])
    end

    it "shows what was done yesterday nowhere but in the agenda, and nothing late when nothing is" do
      task("Purger les radiateurs", "2026-11-17", status: :done, completed_by: user,
                                                  completed_at: Time.zone.parse("2026-11-17 18:00"))
      sign_in

      get today_path

      page = response.parsed_body
      expect(page.at_css("section[aria-labelledby=late]")).to be_nil
      expect(page.text).not_to include("Purger les radiateurs")
      expect(page.text.squish).to include("Rien de prévu pour l'instant")
    end

    it "shows a guest only what is opened to them: today, done and late" do
      ficus = create(:plant, household:, name: "Ficus")
      pool = create(:equipment, household:, name: "Piscine")
      guest = create(:household_member, household:, role: :guest)
      Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}" ] })
      [ [ ficus, "Tailler le ficus" ], [ pool, "Mesurer le pH" ] ].each do |subject, title|
        task = create(:task, household:, subject:, title:, template_key: nil, recurrence_type: "once",
                             recurrence_config: { "due_on" => "2026-11-18" })
        task.occurrences.create!(due_at: Date.new(2026, 11, 18).in_time_zone)
      end
      late = create(:task, household:, subject: pool, title: "Brosser", template_key: nil, recurrence_type: "once",
                           recurrence_config: { "due_on" => "2026-11-16" })
      late.occurrences.create!(due_at: Date.new(2026, 11, 16).in_time_zone)
      sign_in(guest.user)

      get today_path

      page = response.parsed_body
      expect(page.text).to include("Tailler le ficus")
      expect(page.text).not_to include("Mesurer le pH", "Brosser")
      expect(page.at_css("section[aria-labelledby=late]")).to be_nil
    end
  end
end
