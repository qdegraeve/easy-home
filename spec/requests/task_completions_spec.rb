require "rails_helper"

# "Fait" on a task done when needed (Recurrence::OnDemand).
RSpec.describe "Task completions", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }
  let(:user) { create(:household_member, household:, role: :member).user }
  let(:equipment) { create(:equipment, household:, name: "Lave-vaisselle") }
  let(:salt) do
    Tasks::Add.new.call(subject: equipment, params: { title: "Remettre du sel", recurrence_type: "on_demand" }).value!
  end

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  it "is under « Quand il le faut » on today's page, is done from the page of its equipment, which then says so" do
    salt
    sign_in(user)

    get today_path
    expect(response.parsed_body.at_css("section[aria-labelledby=on-demand]").text.squish)
      .to include("Remettre du sel")
    get equipment_path(equipment)
    expect(response.parsed_body.text.squish).to include("Remettre du sel Quand il le faut · jamais fait")

    post task_completion_path(salt), headers: { "HTTP_REFERER" => equipment_url(equipment) }

    expect(response).to redirect_to(equipment_url(equipment))
    expect(flash[:notice]).to eq("Remettre du sel noté pour « Lave-vaisselle ».")
    follow_redirect!
    expect(response.parsed_body.text.squish)
      .to include("Remettre du sel Quand il le faut · dernière fois : lun 16 nov.")
    expect(response.parsed_body.text).to include("Fait aujourd'hui")
  end

  it "is done from its sheet, which shows the last time" do
    sign_in(user)

    post task_completion_path(salt), params: { from: "sheet" }

    expect(response).to redirect_to(task_path(salt))
    follow_redirect!
    expect(response.parsed_body.text.squish)
      .to include("Quand il le faut", "Fait aujourd'hui", "Dernière fois : lun 16 nov.")
  end

  it "says why on a stale page (dated or stopped since), and answers 404 to a guest or another household" do
    dated = Tasks::Add.new.call(subject: equipment, params: { title: "Filtre", due_on: "2026-11-16" }).value!
    sign_in(user)
    post task_completion_path(dated)
    expect(flash[:notice]).to eq("Cette tâche a une date : fais-la depuis sa ligne.")
    salt.update!(active: false)
    post task_completion_path(salt)
    expect(flash[:notice]).to eq("Cette tâche est arrêtée.")

    sign_in(create(:household_member, household:, role: :guest).user)
    post task_completion_path(salt)
    expect(response).to have_http_status(:not_found)

    sign_in(create(:user, :with_household))
    post task_completion_path(salt)
    expect(response).to have_http_status(:not_found)
    expect(salt.occurrences).to be_empty
  end

  it "creates a task done when needed without a date, ignoring a reminder and the importance sent for it" do
    sign_in(user)

    post equipment_tasks_path(equipment), params: {
      task: {
        title: "Liquide de rinçage",
        recurrence_type: "on_demand",
        due_on: "",
        reminder_time: "19:00",
        critical: "1"
      }
    }

    task = equipment.tasks.sole
    expect(task).to have_attributes(recurrence_type: "on_demand", reminder_minute: nil, importance: "flexible")
    expect(task.occurrences).to be_empty
  end

  it "undoes a completion from its toast without opening a due date" do
    sign_in(user)
    post task_completion_path(salt)
    done = salt.occurrences.done.sole

    delete task_occurrences_batch_completion_path, params: { occurrence_ids: [ done.id ] }

    expect(salt.occurrences).to be_empty
  end

  it "offers no Fait on the sheet of a stopped task done when needed" do
    salt.update!(active: false)
    sign_in(user)

    get task_path(salt)

    expect(response.body).not_to include(task_completion_path(salt))
  end

  it "notes it done another day from the dialog its menu opens, never twice on the same day" do
    sign_in(user)

    get new_task_completion_path(salt), headers: { "Turbo-Frame" => "modal" }

    day = response.parsed_body.at_css("turbo-frame#modal form[action='#{task_completion_path(salt)}'] input[name=done_on]")
    expect([ day["min"], day["max"], day["value"] ]).to eq([ "2025-11-16", "2026-11-16", "2026-11-15" ])

    post task_completion_path(salt), params: { done_on: "2026-11-14" }
    expect(flash[:notice]).to eq("Remettre du sel noté pour « Lave-vaisselle ».")
    expect(salt.occurrences.done.sole.completed_at).to eq(Time.zone.parse("2026-11-14 12:00"))

    post task_completion_path(salt), params: { done_on: "2026-11-14" }
    expect(flash[:notice]).to eq("Elle a déjà été faite ce jour-là.")
    post task_completion_path(salt), params: { done_on: "hier" }
    expect(flash[:notice]).to eq("Ce jour n'est pas une date.")
    expect(salt.occurrences.done.count).to eq(1)
  end
end
