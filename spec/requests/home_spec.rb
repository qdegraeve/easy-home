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
        "Prochaine tâche : Arroser Cactus, dans 8 j",
        "Voir les plantes"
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

  describe "GET / the agenda, list view" do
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

    before do
      sam = create(:household_member, household:, user: create(:user, name: "Sam")).user
      task("Sortir la poubelle", "2026-11-17", status: :done, completed_by: sam,
                                               completed_at: Time.zone.parse("2026-11-17 19:00"))
      task("Rentrer la poubelle", "2026-11-17", status: :missed, completed_at: Time.zone.parse("2026-11-18 01:00"))
      task("Mesurer le pH", "2026-11-16")
      task("Changer les draps", "2026-11-19")
      task("Nettoyer le skimmer", "2026-11-21")
      task("Détartrer", "2026-11-24")
      task("Vidanger", "2026-11-26")
      post session_path, params: { email: user.email, password: "passwordpassword" }
    end

    it "says hello, how much is left today, and folds yesterday with what was done, by whom, and what was not" do
      get root_path

      page = response.parsed_body
      expect(page.at_css("h1").text).to eq("Agenda")
      expect(page.text.squish).to include("18 novembre 2026 Bonjour Léa. 1 chose à faire aujourd'hui.")
      yesterday = page.at_css("details#yesterday")
      expect(yesterday["open"]).to be_nil
      expect(yesterday.at_css("summary").text.squish).to eq("Hier · 1 fait, 1 non fait")
      expect(yesterday.text.squish).to include("Sortir la poubelle S par Sam · 19 h 00",
                                               "Rentrer la poubelle Non fait, prévu le mar 17 nov.")
      expect(yesterday.at_css("button[aria-label^='Annuler « Sortir la poubelle »']")).to be_present
    end

    it "lists late, then tomorrow, the rest of the week and the next week, nothing further" do
      get root_path

      page = response.parsed_body
      sections = page.css("main section h2").map { |heading| heading.text.squish }
      expect(sections).to eq([ "En retard · 1", "Demain · 1", "Cette semaine · 1", "La semaine prochaine · 1" ])
      expect(page.at_css("section[aria-labelledby=tomorrow]").text).to include("Changer les draps")
      expect(page.at_css("section[aria-labelledby=this-week]").text).to include("Nettoyer le skimmer")
      expect(page.at_css("section[aria-labelledby=next-days]").text).to include("Détartrer")
      expect(page.text).not_to include("Vidanger")
    end

    it "says what was noted as missed last night, whatever its due date, once: not again when open in the late list" do
      task("Arroser le basilic", "2026-11-14", status: :missed, completed_at: Time.zone.parse("2026-11-18 01:00"))
      reopened = task("Arroser la menthe", "2026-11-17", status: :missed,
                                                         completed_at: Time.zone.parse("2026-11-18 01:00"))
      reopened.task.occurrences.create!(due_at: reopened.due_at, reopened_after_miss: true)

      get root_path

      page = response.parsed_body
      expect(page.at_css("details#yesterday summary").text.squish).to eq("Hier · 1 fait, 2 non faits")
      expect(page.at_css("details#yesterday").text).to include("Arroser le basilic")
      expect(page.at_css("details#yesterday").text).not_to include("Arroser la menthe")
      expect(page.at_css("section[aria-labelledby=late]").text).to include("Arroser la menthe")
    end

    it "never lists tomorrow twice: on a Sunday, Monday is tomorrow, then comes next week" do
      travel_to(Time.zone.parse("2026-11-22 10:00"))
      task("Sortir le bac", "2026-11-23")

      get root_path

      page = response.parsed_body
      expect(page.at_css("section[aria-labelledby=tomorrow]").text).to include("Sortir le bac")
      expect(page.at_css("section[aria-labelledby=next-days]").text).to include("Détartrer")
      expect(page.at_css("section[aria-labelledby=next-days]").text).not_to include("Sortir le bac")
    end

    it "shows the week, today first in color, a dot on the busy days, each day with a list on the page leading to it" do
      get root_path

      days = response.parsed_body.css("ol[aria-label='Les jours de la semaine'] li > *")
      expect(days.map { |day| day.at_css(".sr-only").text }.first(2))
        .to eq([ "16 novembre 2026", "17 novembre 2026, quelque chose de prévu ou de fait" ])
      expect(days.map { |day| day["href"] }).to eq([ nil, "#yesterday", "#late", "#tomorrow", "#this-week",
                                                     "#this-week", "#this-week" ])
      expect(days[2]["aria-current"]).to eq("date")
      busy = days.map { |day| day.at_css("span.bg-action, span.bg-white").present? }
      expect(busy).to eq([ false, true, true, true, false, true, false ])
    end
  end

  describe "GET / the agenda, with only the past to show" do
    include ActiveSupport::Testing::TimeHelpers

    around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

    let(:user) { create(:user, :with_household) }
    let(:household) { user.households.sole }

    before { post session_path, params: { email: user.email, password: "passwordpassword" } }

    it "shows a one-off task done yesterday, undoable, with the week leading to it" do
      task = create(:task, household:, title: "Purger les radiateurs", template_key: nil, recurrence_type: "once",
                           recurrence_config: { "due_on" => "2026-11-17" })
      task.occurrences.create!(due_at: Date.new(2026, 11, 17).in_time_zone, status: :done, completed_by: user,
                               completed_at: Time.zone.parse("2026-11-17 18:00"))

      get root_path

      page = response.parsed_body
      expect(page.at_css("details#yesterday").text).to include("Purger les radiateurs")
      expect(page.at_css("details#yesterday button[aria-label^='Annuler']")).to be_present
      expect(page.css("ol[aria-label='Les jours de la semaine'] a").map { |day| day["href"] })
        .to all(satisfy { |href| page.at_css(href).present? })
    end

    it "shows no week and no link to a list when there is nothing at all" do
      get root_path

      expect(response.parsed_body.at_css("ol[aria-label='Les jours de la semaine']")).to be_nil
      expect(response.parsed_body.text.squish).to include("Rien de prévu pour l'instant")
    end
  end

  describe "GET / the agenda of a guest" do
    include ActiveSupport::Testing::TimeHelpers

    around { |example| travel_to(Time.zone.parse("2026-11-18 10:00")) { example.run } }

    it "shows only what is opened to them: yesterday, today, done, the days ahead and the dots of the week" do
      household = create(:household)
      ficus = create(:plant, household:, name: "Ficus")
      pool = create(:equipment, household:, name: "Piscine")
      guest = create(:household_member, household:, role: :guest)
      Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}" ] })
      [ [ ficus, "Tailler le ficus" ], [ pool, "Mesurer le pH" ] ].each do |subject, title|
        task = create(:task, household:, subject:, title:, template_key: nil, recurrence_type: "once",
                             recurrence_config: { "due_on" => "2026-11-20" })
        task.occurrences.create!(due_at: Date.new(2026, 11, 17).in_time_zone, status: :done,
                                 completed_at: Time.zone.parse("2026-11-17 18:00"))
        task.occurrences.create!(due_at: Date.new(2026, 11, 18).in_time_zone, status: :done,
                                 completed_at: Time.zone.parse("2026-11-18 08:00"))
        task.occurrences.create!(due_at: Date.new(2026, 11, 20).in_time_zone)
      end
      other = create(:task, household:, subject: pool, title: "Brosser", template_key: nil, recurrence_type: "once",
                            recurrence_config: { "due_on" => "2026-11-21" })
      other.occurrences.create!(due_at: Date.new(2026, 11, 21).in_time_zone)
      post session_path, params: { email: guest.user.email, password: "passwordpassword" }

      get root_path

      page = response.parsed_body
      expect(page.text).to include("Tailler le ficus")
      expect(page.text).not_to include("Mesurer le pH", "Brosser")
      expect(page.at_css("details#yesterday summary").text.squish).to eq("Hier · 1 fait")
      busy = page.css("ol[aria-label='Les jours de la semaine'] .sr-only").map { |day| day.text.include?("prévu") }
      expect(busy).to eq([ false, true, true, false, true, false, false ])
    end
  end
end
