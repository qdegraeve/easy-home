require "rails_helper"

RSpec.describe "Agenda, a day and what is late", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  # Thursday December 10th 2026.
  around { |example| travel_to(Time.zone.parse("2026-12-10 10:00")) { example.run } }

  let(:user) { create(:user, :with_household, name: "Léa") }
  let(:household) { user.households.first }

  def task(title, type, config, due_on: nil, **attributes)
    created = create(:task, household:, title:, template_key: nil, recurrence_type: type,
                            recurrence_config: config, **attributes)
    created.occurrences.create!(due_at: Date.parse(due_on).in_time_zone) if due_on
    created
  end

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def rows(page, id)
    page.css("section[aria-labelledby=#{id}] li").map { |row| row.text.squish }
  end

  def headings(page)
    page.css("main section h2").map { |heading| heading.text.squish }
  end

  describe "GET /agenda/days/:date" do
    it "redirects a visitor to the sign in form" do
      get agenda_day_path("2026-12-10")

      expect(response).to redirect_to(new_session_path)
    end

    it "shows a past day: who did what and when, undoable, and what was missed" do
      plants = %w[Basilic Ficus].map { |name| create(:plant, household:, name:) }
      plants.each do |plant|
        watering = create(:task, household:, subject: plant)
        watering.occurrences.create!(due_at: Date.new(2026, 12, 3).in_time_zone, status: :done, completed_by: user,
                                     completed_at: Time.zone.parse("2026-12-03 18:10"))
      end
      bins = task("Sortir la poubelle grise", "once", { "due_on" => "2026-12-03" }, importance: :critical)
      bins.occurrences.create!(due_at: Date.new(2026, 12, 3).in_time_zone, status: :missed,
                               completed_at: Time.zone.parse("2026-12-04 02:00"))
      sign_in

      get agenda_day_path("2026-12-03")

      page = response.parsed_body
      expect(page.at_css("h1").text.squish).to eq("Jeudi 3 décembre")
      expect(page.text).to include("Il y a 7 jours")
      expect(headings(page)).to eq([ "Fait · 2", "Non fait ou reporté · 1" ])
      expect(rows(page, "day-done").map { |row| row[/\A\S+/] }).to contain_exactly("Basilic", "Ficus")
      expect(rows(page, "day-not-done")).to eq([ "Sortir la poubelle grise Non fait, prévu le jeu 3 déc." ])
      expect(page.css("section[aria-labelledby=day-done] button[aria-label^='Annuler']").size).to eq(2)
      expect(page.css("section[aria-labelledby=day-done] li a").map { |link| link["href"] })
        .to contain_exactly(*plants.map { |plant| plant_path(plant) })
      expect(page.at_css("section[aria-labelledby=day-not-done] li a")["href"]).to eq(task_path(bins))
      expect(page.text).not_to include("Voir tout l'historique") # a day is its own history
    end

    it "shows today: what is due with Fait and Reporter, then what was done" do
      task("Changer les draps", "once", { "due_on" => "2026-12-10" }, due_on: "2026-12-10")
      done = task("Vider le lave-vaisselle", "once", { "due_on" => "2026-12-10" }, due_on: "2026-12-10")
      Tasks::Complete.new.call(occurrence: done.pending_occurrence, user:)
      sign_in

      get agenda_day_path("2026-12-10")

      page = response.parsed_body
      expect(headings(page)).to eq([ "À faire · 1", "Fait · 1" ])
      expect(page.at_css("button[aria-label='Marquer comme fait : Changer les draps']")).to be_present
      expect(page.at_css("button[aria-label='Reporter à demain : Changer les draps']")).to be_present
      expect(page.text).not_to include("Voir tout l'historique")
    end

    it "shows a day ahead: the rhythm of what is planned, the waterings together, what is only probable" do
      pool = create(:equipment, household:, name: "Piscine", kind: "pool")
      task("Nettoyer le skimmer", "fixed", { "anchor_on" => "2026-12-12", "interval" => 1, "unit" => "weeks" },
           due_on: "2026-12-12", subject: pool)
      task("Changer les draps", "sliding", { "interval" => 1, "unit" => "weeks" }, due_on: "2026-12-05")
      %w[Basilic Ficus].each do |name|
        create(:plant, :watered, household:, name:, interval_days: 3,
                                 last_watered_at: Time.zone.parse("2026-12-10 08:00"))
      end
      sign_in

      # The skimmer every Saturday from the 12th; the waterings on the 13th, then probably the 16th and the 19th.
      get agenda_day_path("2026-12-19")

      expect(rows(response.parsed_body, "day-planned")).to eq([
        "Nettoyer le skimmer Piscine · Chaque semaine, le samedi",
        "Arroser · 2 plantes Prévu si fait à temps · Basilic et Ficus"
      ])

      get agenda_day_path("2026-12-17")

      expect(rows(response.parsed_body, "day-planned")).to eq([ "Changer les draps Prévu si fait à temps" ])
      tiles = response.parsed_body.css("section[aria-labelledby=day-planned] li span[data-ink]")
      expect(tiles.map { |tile| tile["data-ink"] }).to eq([ "lilac" ])
    end

    it "only says what is planned on a day ahead, without Fait: it may have been done early today" do
      pool = create(:equipment, household:, name: "Piscine", kind: "pool")
      ph = task("Mesurer le pH", "sliding", { "interval" => 1, "unit" => "weeks" }, due_on: "2026-12-10", subject: pool)
      Tasks::Complete.new.call(occurrence: ph.pending_occurrence, user:)
      sign_in

      get agenda_day_path("2026-12-17")

      page = response.parsed_body
      expect(rows(page, "day-planned")).to eq([ "Mesurer le pH Piscine · Toutes les semaines" ])
      expect(page.at_css("button[aria-label^='Marquer comme fait']")).to be_nil
    end

    it "says when nothing happens, and leaves a date it cannot read" do
      sign_in

      get agenda_day_path("2026-12-24")

      expect(response.parsed_body.at_css("#day-nothing").text).to eq("Rien ce jour-là.")

      get agenda_day_path("2026-02-31")

      expect(response).to redirect_to(agenda_path)
    end

    it "goes back to the week of the day, in the agenda's tab" do
      sign_in

      get agenda_day_path("2026-12-24")

      page = response.parsed_body
      expect(page.at_css("header a")["href"]).to eq(agenda_path(week: "2026-12-24"))
      expect(page.at_css("nav[aria-label=Sections] a[aria-current=true]").text.squish).to eq("Agenda")
    end

    it "shows a guest only what is opened to them" do
      pool = create(:equipment, household:, name: "Piscine", kind: "pool")
      task("Mesurer le pH", "once", { "due_on" => "2026-12-12" }, due_on: "2026-12-12", subject: pool)
      task("Sortir la poubelle", "once", { "due_on" => "2026-12-12" }, due_on: "2026-12-12")
      guest = create(:household_member, household:, role: :guest)
      Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Equipment:#{pool.id}" ] })
      sign_in(guest.user)

      get agenda_day_path("2026-12-12")

      expect(rows(response.parsed_body, "day-planned")).to eq([ "Mesurer le pH Piscine · Une fois" ])
    end
  end

  describe "GET /agenda/late" do
    it "lists what is late, the task that must not be missed first, with Fait and Reporter" do
      task("Purger les radiateurs", "once", { "due_on" => "2026-12-04" }, due_on: "2026-12-04")
      task("Sortir la poubelle", "once", { "due_on" => "2026-12-09" }, due_on: "2026-12-09", importance: :critical)
      task("Changer les draps", "once", { "due_on" => "2026-12-10" }, due_on: "2026-12-10")
      sign_in

      get agenda_late_path

      page = response.parsed_body
      expect(headings(page)).to eq([ "En retard · 2" ])
      expect(rows(page, "late").map { |row| row[/\A\D+?(?= ·| prévu)/] })
        .to eq([ "Sortir la poubelle", "Purger les radiateurs" ])
      expect(page.at_css("button[aria-label='Reporter à demain : Purger les radiateurs']")).to be_present
      expect(page.text).not_to include("Changer les draps")
    end

    it "goes back to the agenda, in its tab" do
      sign_in

      get agenda_late_path

      page = response.parsed_body
      expect(page.at_css("header a")["href"]).to eq(agenda_path)
      expect(page.at_css("nav[aria-label=Sections] a[aria-current=true]").text.squish).to eq("Agenda")
    end

    it "says when nothing is late anymore" do
      sign_in

      get agenda_late_path

      expect(response.parsed_body.at_css("#late-nothing").text).to eq("Plus rien en retard.")
    end
  end

  describe "in the dialog over the agenda" do
    let(:frame) do
      { "Turbo-Frame" => "modal", "Referer" => "http://www.example.com#{agenda_month_path(month: '2026-12')}" }
    end

    before do
      %w[Basilic Ficus].each do |name|
        create(:plant, :watered, household:, name:, interval_days: 3,
                                 last_watered_at: Time.zone.parse("2026-12-05 18:00"))
      end
      sign_in
    end

    it "has a close button, its content targets the page, and Tout arroser comes back to the agenda behind" do
      get agenda_late_path, headers: frame

      page = response.parsed_body
      expect(page.at_css("turbo-frame#modal")["target"]).to eq("_top")
      expect(page.at_css("button[aria-label=Fermer]")).to be_present
      expect(page.at_css("a[href='#{agenda_path}']")).to be_nil
      expect(page.at_css("input[name=return_to]")["value"]).to eq(agenda_month_path(month: "2026-12"))
      # Its "Fait" menus apart from those of the same rows on the page behind (home: late).
      expect(page.css("[popover]").map { |menu| menu["id"] }).to eq([ "modal_late_waterings_done_menu" ])
    end

    it "is a page of its own without the frame, the way back instead of the close button" do
      get agenda_late_path

      page = response.parsed_body
      expect(page.css("turbo-frame#modal").size).to eq(1) # the one of the layout, empty
      expect(page.at_css("header a[href='#{agenda_path}']").text.squish).to eq("← Agenda")
      expect(page.at_css("main button[aria-label=Fermer]")).to be_nil
    end

    it "keeps the page itself as the way back when the Referer cannot be read" do
      get agenda_late_path, headers: frame.merge("Referer" => "http://exa mple.com/%%")

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.at_css("input[name=return_to]")["value"]).to eq(agenda_late_path)
    end

    it "is the same sheet in the Android app, rather than a screen of its own" do
      app = { "User-Agent" => "Mozilla/5.0 (Linux; Android 17) Hotwire Native Android; Turbo Native Android" }

      get agenda_month_path, headers: app

      page = response.parsed_body
      expect(page.at_css("dialog#modal-dialog")).to be_present
      expect(page.at_css("table a")["data-turbo-frame"]).to eq("modal")
    end
  end
end
