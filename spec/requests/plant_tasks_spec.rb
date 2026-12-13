require "rails_helper"

RSpec.describe "Plant tasks", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }
  let(:user) { create(:household_member, household:, role: :member).user }
  let(:plant) { create(:plant, :watered, household:, name: "Citronnier") }
  let(:once_params) { { task: { title: "Tailler", recurrence_type: "once", due_on: "2026-11-30" } } }

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  def add_task(params = once_params[:task])
    Tasks::Add.new.call(subject: plant, params:).value!
  end

  it "adds a task and shows it on the plant page" do
    sign_in(user)

    post plant_tasks_path(plant), params: once_params

    expect(response).to redirect_to(plant_path(plant))
    follow_redirect!
    expect(response.body).to include("Tâche « Tailler » ajoutée.", "Une fois", "dans 14 j")
    expect(response.body).to include("Marquer comme fait : Tailler (Citronnier)")
    # Without tile: it would be the plant's again.
    expect(response.parsed_body.css("section[aria-labelledby=tasks] [data-tile]")).to be_empty
  end

  it "renders the form again without a title" do
    sign_in(user)

    post plant_tasks_path(plant), params: { task: once_params[:task].merge(title: " ") }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Tâche doit être rempli(e)")
  end

  it "on an archived plant, forbids adding and editing, but allows deleting" do
    task = add_task
    Plants::Archive.new.call(plant:)
    sign_in(user)

    get new_plant_task_path(plant)
    expect(response).to have_http_status(:forbidden)
    post plant_tasks_path(plant), params: once_params
    expect(response).to have_http_status(:forbidden)
    get edit_task_path(task)
    expect(response).to have_http_status(:forbidden)
    patch task_path(task), params: { task: { title: "X", due_on: "2026-12-01" } }
    expect(response).to have_http_status(:forbidden)
    expect(plant.tasks.count).to eq(2)

    delete task_path(task)
    expect(response).to redirect_to(plant_path(plant))
    expect(plant.tasks.count).to eq(1)
  end

  it "edits a repeating task: next date and interval" do
    task = add_task(title: "Engrais", recurrence_type: "sliding", due_on: "2026-11-20", interval: "14", unit: "days")
    sign_in(user)

    get edit_task_path(task)
    expect(response.body).to include("Prochaine fois le", 'value="2026-11-20"', 'value="14"')
    rhythm = response.parsed_body.at_css("input[name='task[recurrence_type]'][value=sliding]")
    expect(rhythm["checked"]).to eq("checked")

    patch task_path(task),
      params: { task: { title: "Engrais", due_on: "2026-11-22", interval: "21", unit: "days" } }

    expect(task.reload.recurrence.interval_days).to eq(21)
    expect(task.pending_occurrence.due_at).to eq(Time.zone.parse("2026-11-22 00:00"))
  end

  it "marks a task as one that must not be missed, and back" do
    task = add_task
    sign_in(user)

    patch task_path(task), params: { task: { title: "Tailler", due_on: "2026-12-01", critical: "1" } }
    expect(task.reload).to be_critical
    get edit_task_path(task)
    expect(response.parsed_body.at_css("input[type=checkbox][name='task[critical]']")["checked"]).to eq("checked")

    patch task_path(task), params: { task: { title: "Tailler", due_on: "2026-12-01", critical: "0" } }
    expect(task.reload).to be_flexible
  end

  it "edits then deletes a manual task" do
    task = add_task
    sign_in(user)

    patch task_path(task), params: { task: { title: "Tailler court", due_on: "2026-12-01" } }
    expect(response).to redirect_to(task_path(task))
    expect(task.reload.pending_occurrence.due_at).to eq(Time.zone.parse("2026-12-01 00:00"))

    delete task_path(task)
    expect(response).to redirect_to(plant_path(plant))
    expect(Task.exists?(task.id)).to be(false)
  end

  it "lets neither edit nor delete the watering task from here" do
    sign_in(user)

    get edit_task_path(plant.watering_task)
    expect(response).to have_http_status(:forbidden)
    delete task_path(plant.watering_task)
    expect(response).to have_http_status(:forbidden)
    expect(plant.reload.watering_task).to be_present
  end

  it "keeps the task form on the plant: no plant of another household through the URL" do
    other_plant = create(:plant, :watered, household: create(:household))
    sign_in(user)

    post plant_tasks_path(other_plant), params: once_params

    expect(response).to have_http_status(:not_found)
    expect(other_plant.tasks.count).to eq(1)
  end

  describe "access denied" do
    let(:task) { add_task }
    let(:requests) do
      {
        "sheet" => -> { get task_path(task) },
        "new form" => -> { get new_plant_task_path(plant) },
        "create" => -> { post plant_tasks_path(plant), params: once_params },
        "edit form" => -> { get edit_task_path(task) },
        "update" => -> { patch task_path(task), params: { task: { title: "X", due_on: "2026-12-01" } } },
        "destroy" => -> { delete task_path(task) }
      }
    end

    {
      "a guest of the household" => -> { create(:household_member, household:, role: :guest).user },
      "a user of another household" => -> { create(:user, :with_household) }
    }.each do |intruder_label, intruder|
      [ "sheet", "new form", "create", "edit form", "update", "destroy" ].each do |action|
        it "answers 404 to #{intruder_label} on #{action}, without changing anything" do
          task
          sign_in(instance_exec(&intruder))

          instance_exec(&requests.fetch(action))

          expect(response).to have_http_status(:not_found)
          expect(task.reload.title).to eq("Tailler")
          expect(plant.tasks.count).to eq(2)
        end
      end
    end
  end

  describe "home page" do
    it "shows neither tasks of another household of the user, nor stopped tasks" do
      other_household = create(:household_member, user:, role: :manager).household
      create(:plant, :watered, household: other_household, name: "Ailleurs", interval_days: 1)
      stopped = add_task(title: "Arrêtée", recurrence_type: "once", due_on: "2026-11-15")
      stopped.update!(active: false)
      sign_in(user)
      post household_selection_path(household)

      get today_path

      expect(response.body).not_to include("Ailleurs", "Arrêtée")
    end

    it "lists the waterings and other tasks of the day, the late ones first, nothing ahead" do
      add_task(title: "Engrais", recurrence_type: "once", due_on: "2026-11-15")
      add_task(title: "Rempoter", recurrence_type: "once", due_on: "2026-12-15")
      plant.watering_task.pending_occurrence.update!(due_at: Time.zone.parse("2026-11-16 00:00"))
      sign_in(user)

      get today_path

      expect(response.body).to include("En retard · 1", "Aujourd&#39;hui · 1", "Engrais")
      expect(response.body).not_to include("Rempoter")

      get agenda_late_path

      expect(response.body).to include("En retard · 1", "Marquer comme fait : Engrais (Citronnier)", "prévu hier")
      expect(response.body).not_to include("J&#39;ai arrosé : Citronnier")
    end
  end
end
