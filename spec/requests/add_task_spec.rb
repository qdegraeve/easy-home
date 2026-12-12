require "rails_helper"

# Adding a task from Tâches and the agenda (UX review v3): "Pour" (the house, an equipment, a plant), the day it was
# added from as its first date, and back where it was added from.
RSpec.describe "Add a task from Tâches and the agenda", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  # Thursday December 10th 2026.
  around { |example| travel_to(Time.zone.parse("2026-12-10 10:00")) { example.run } }

  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }
  let(:task_params) { { task: { title: "Vider le filtre", recurrence_type: "once", due_on: "2026-12-12" } } }
  let(:native) { { "User-Agent" => "Mozilla/5.0 (Linux; Android 17) Hotwire Native Android" } }

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  it "offers a + in the banner of Aujourd'hui, the history and the agenda, coming back there" do
    sign_in

    { today_path => today_path, history_path => history_path, agenda_path => agenda_path,
      agenda_month_path(month: "2026-12") => agenda_month_path(month: "2026-12") }.each do |page_path, back|
      get page_path

      link = response.parsed_body.at_css("a#add-task")
      expect(link["href"]).to eq(new_task_path(return_to: back)), page_path
      expect(link["aria-label"]).to eq("Ajouter une tâche")
    end
  end

  it "offers no button to a guest, who may not add a task of the house" do
    guest = create(:household_member, household:, role: :guest)
    sign_in(guest.user)

    [ today_path, agenda_path, agenda_day_path("2026-12-12") ].each do |page_path|
      get page_path

      expect(response.parsed_body.at_css("a#add-task, a#day-add")).to be_nil, page_path
    end
  end

  it "adds on a day ahead or today from its modal, back to the agenda behind, never on a day past" do
    sign_in

    get agenda_day_path("2026-12-12")
    link = response.parsed_body.at_css("a#day-add")
    expect(link.text.squish).to eq("Ajouter le sam 12 déc.")
    expect(link["href"])
      .to eq(new_task_path(on: "2026-12-12", return_to: agenda_path(week: "2026-12-12")))

    # In the dialog over the month: back to the month.
    month = agenda_month_path(month: "2026-12")
    get agenda_day_path("2026-12-12"), headers: { "Turbo-Frame" => "modal", "Referer" => "http://www.example.com#{month}" }
    expect(response.parsed_body.at_css("a#day-add")["href"]).to eq(new_task_path(on: "2026-12-12", return_to: month))

    get agenda_day_path("2026-12-10")
    expect(response.parsed_body.at_css("a#day-add")).to be_present

    get agenda_day_path("2026-12-09")
    expect(response.parsed_body.at_css("a#day-add")).to be_nil
  end

  it "opens the form on the day given, for the house, with Pour: the house, the equipment, the active plants" do
    pool = create(:equipment, household:, name: "Piscine", kind: "pool")
    create(:plant, household:, name: "Ficus")
    create(:plant, household:, name: "Ancienne", archived_at: 1.day.ago)
    sign_in
    keep = { on: "2026-12-12", return_to: agenda_path(week: "2026-12-12") }

    get new_task_path(**keep)

    page = response.parsed_body
    expect(page.at_css("input[name='task[due_on]']")["value"]).to eq("2026-12-12")
    expect(page.at_css("input[name=return_to]")["value"]).to eq(agenda_path(week: "2026-12-12"))
    back = page.css("header a").find { |link| link.text.include?("← Retour") }
    expect(back["href"]).to eq(agenda_path(week: "2026-12-12"))
    expect(page.css("select#task-for optgroup").map { |group| group["label"] })
      .to eq([ "La maison", "Équipements", "Plantes" ])
    options = page.css("select#task-for option").map { |option| [ option.text, option["value"], option["selected"] ] }
    expect(options).to eq([
      [ "La maison", new_task_path(**keep), "selected" ],
      [ "Piscine", new_equipment_task_path(pool, **keep), nil ],
      [ "Ficus", new_plant_task_path(Plant.find_by!(name: "Ficus"), **keep), nil ]
    ])

    get new_equipment_task_path(pool, **keep)

    expect(response.parsed_body.at_css("select#task-for option[selected]").text).to eq("Piscine")
  end

  it "keeps today for a day past or unreadable" do
    sign_in

    %w[2026-12-01 nope].each do |on|
      get new_task_path(on:)

      expect(response.parsed_body.at_css("input[name='task[due_on]']")["value"]).to eq("2026-12-10"), on
    end
  end

  it "comes back where the task was added from, never to another site, and closes the form in the Android app" do
    sign_in

    post tasks_path, params: task_params.merge(return_to: agenda_path(week: "2026-12-12"))
    expect(response).to redirect_to(agenda_path(week: "2026-12-12"))
    expect(flash[:notice]).to eq("Tâche « Vider le filtre » ajoutée.")

    [ "//elsewhere.example/agenda", "/\t/elsewhere.example", "/\\elsewhere.example", "https://elsewhere.example" ]
      .each do |elsewhere|
        post tasks_path, params: task_params.merge(return_to: elsewhere)
        expect(response).to redirect_to(house_tasks_path), elsewhere
      end

    post tasks_path, params: task_params.merge(return_to: root_path), headers: native
    expect(response).to redirect_to(%r{/resume_historical_location})
    expect(household.tasks.where(title: "Vider le filtre").count).to eq(6)
  end

  it "keeps the day and the way back when the form comes back with an error" do
    create(:equipment, household:, name: "Piscine", kind: "pool")
    sign_in

    post tasks_path, params: { task: { title: "", recurrence_type: "once", due_on: "2026-12-12" }, on: "2026-12-12",
                               return_to: agenda_path(week: "2026-12-12") }

    expect(response).to have_http_status(:unprocessable_content)
    page = response.parsed_body
    expect(page.at_css("input[name=on]")["value"]).to eq("2026-12-12")
    expect(page.at_css("input[name=return_to]")["value"]).to eq(agenda_path(week: "2026-12-12"))
    expect(page.at_css("select#task-for option", text: "Piscine")["value"])
      .to include("on=2026-12-12")
  end
end
