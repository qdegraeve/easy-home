require "rails_helper"

RSpec.describe "Equipment", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household, name: "Maison") }
  let(:user) { create(:household_member, household:, role: :member).user }

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  it "adds an equipment named after its kind, then shows it with its notes as plain text" do
    sign_in(user)

    post equipment_index_path,
      params: { equipment: { kind: "dishwasher", name: "", notes: "<b>Filtre</b> réf. 42\nSel" } }

    equipment = household.equipment.sole
    expect(equipment).to have_attributes(kind: "dishwasher", name: "Lave-vaisselle")
    expect(response).to redirect_to(new_equipment_suggestions_path(equipment)) # its suggested upkeep first
    get equipment_path(equipment)
    expect(response.body).to include("&lt;b&gt;Filtre&lt;/b&gt; réf. 42\n<br />Sel")
    expect(response.parsed_body.text.squish).to include("Lave-vaisselle", "Aucune tâche d'entretien")
  end

  it "keeps the typed values when the kind is missing" do
    sign_in(user)

    post equipment_index_path, params: { equipment: { kind: "", name: "Clim" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('value="Clim"')
    expect(Equipment.count).to eq(0)
  end

  it "lists its tasks with their rhythm, adds one from its page, and shows its history" do
    equipment = create(:equipment, household:, kind: "dishwasher", name: "Lave-vaisselle")
    sign_in(user)

    post equipment_tasks_path(equipment), params: { task: { title: "Nettoyer le filtre", recurrence_type: "sliding",
                                                            due_on: "2026-11-16", interval: "1", unit: "months" } }
    task = equipment.tasks.sole
    expect(response).to redirect_to(equipment_path(equipment))

    follow_redirect!
    expect(response.parsed_body.text.squish).to include("Nettoyer le filtre Tous les mois · aujourd'hui")
    # In its sheet, its tasks have no tile: it would be the equipment's again.
    expect(response.parsed_body.css("section[aria-labelledby=tasks] [data-tile]")).to be_empty
    # The next one in the bar of the sheet, to be done at once.
    expect(response.parsed_body.at_css("section[aria-labelledby=next-task]").text.squish)
      .to eq("Nettoyer le filtre aujourd'hui · Tous les mois")
    expect(response.parsed_body.at_css("button[aria-label=\"C'est fait : Nettoyer le filtre\"]")).to be_present
    create(:photo, subject: equipment)
    get today_path
    expect(response.parsed_body.text.squish).to include("Nettoyer le filtre Lave-vaisselle · aujourd'hui")
    # Elsewhere, the tile of the equipment: its photo, not a drawing of the title of the task (a filter, a wrench).
    row = response.parsed_body.css("[data-row]").find { |line| line.text.include?("Nettoyer le filtre") }
    expect(row.at_css("[data-tile] img")).to be_present

    Tasks::Complete.new.call(occurrence: task.pending_occurrence, user:)
    get equipment_path(equipment, tab: "history")
    expect(response.parsed_body.text.squish).to include("Nettoyer le filtre Lave-vaisselle · par toi")
    expect(response.parsed_body.css("main [data-row] [data-tile]")).to be_empty
  end

  it "draws the tabs and the blocks of the open one in the sky of the equipment, lighter from one tab to the next" do
    equipment = create(:equipment, household:, kind: "dishwasher", name: "Lave-vaisselle")
    sign_in(user)

    get equipment_path(equipment, tab: "comments")

    tabs = response.parsed_body.css("nav[aria-label=\"Parties de l'équipement\"] a")
    expect(tabs.map { |tab| [ tab["data-ink"], tab["data-shade"] ] })
      .to eq([ [ "sky", nil ], [ "sky", "1" ], [ "sky", "2" ], [ "sky", "3" ] ])
  end

  it "lists the equipment of the household not another household's" do
    pool = create(:equipment, household:, name: "Piscine")
    Tasks::Add.new.call(subject: pool, params: { title: "pH", due_on: "2026-11-19" })
    create(:equipment, name: "Voisin")
    sign_in(user)

    get equipment_index_path
    expect(response.parsed_body.text.squish).to include("Piscine Lave-vaisselle · dans 3 j")
    expect(response.body).not_to include("Voisin")
  end

  it "edits it, kind included, then deletes it with its tasks and their history" do
    equipment = create(:equipment, household:, kind: "dishwasher")
    task = Tasks::Add.new.call(subject: equipment, params: { title: "Filtre", due_on: "2026-11-16" }).value!
    sign_in(user)

    patch equipment_path(equipment), params: { equipment: { kind: "washing_machine", name: "Lave-linge du bas" } }
    expect(equipment.reload).to have_attributes(kind: "washing_machine", name: "Lave-linge du bas")

    delete equipment_path(equipment)
    expect(response).to redirect_to(equipment_index_path)
    expect([ Equipment.count, Task.where(id: task.id).count, TaskOccurrence.where(task_id: task.id).count ])
      .to eq([ 0, 0, 0 ])
  end

  it "preselects the kind given in the link, ignores an unknown one, and re-renders an invalid change" do
    equipment = create(:equipment, household:, name: "Piscine")
    sign_in(user)

    get new_equipment_path(kind: "pool")
    expect(response.parsed_body.at_css("input[name='equipment[kind]'][value=pool]")["checked"]).to eq("checked")
    get new_equipment_path(kind: "spaceship")
    expect(response.parsed_body.css("input[name='equipment[kind]'][checked]")).to be_empty

    get edit_equipment_path(equipment)
    expect(response.body).to include('value="Piscine"')
    patch equipment_path(equipment), params: { equipment: { kind: "spaceship" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(equipment.reload.kind).to eq("dishwasher")
  end

  it "keeps working for an equipment whose kind left the catalogue, shown as Autre" do
    equipment = create(:equipment, household:, name: "Vieux poêle")
    equipment.update_column(:kind, "stove")
    Tasks::Add.new.call(subject: equipment, params: { title: "Ramoner", due_on: "2026-11-16" })
    sign_in(user)

    get today_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text.squish).to include("Ramoner Vieux poêle · aujourd'hui")
    get equipment_index_path
    expect(response.parsed_body.text.squish).to include("Vieux poêle Autre · aujourd'hui")
    get equipment_path(equipment)
    expect(response).to have_http_status(:ok)
    patch equipment_path(equipment), params: { equipment: { name: "Poêle du salon" } }
    expect(equipment.reload.name).to eq("Poêle du salon")
  end

  it "offers months as the unit of a task of an equipment" do
    equipment = create(:equipment, household:)
    sign_in(user)

    get new_equipment_task_path(equipment)

    expect(response.parsed_body.at_css("select[name='task[unit]'] option[selected]")["value"]).to eq("months")
  end

  describe "access denied" do
    let(:equipment) { create(:equipment, household:) }

    {
      "a guest of the household" => ->(household) { create(:household_member, household:, role: :guest).user },
      "a user of another household" => ->(_household) { create(:user, :with_household) }
    }.each do |label, intruder|
      it "answers 404 to #{label} on its page, its edit, its tasks and its deletion, changing nothing" do
        equipment
        sign_in(instance_exec(household, &intruder))

        get equipment_path(equipment)
        expect(response).to have_http_status(:not_found)
        get edit_equipment_path(equipment)
        expect(response).to have_http_status(:not_found)
        get new_equipment_task_path(equipment)
        expect(response).to have_http_status(:not_found)
        patch equipment_path(equipment), params: { equipment: { name: "X" } }
        expect(response).to have_http_status(:not_found)
        post equipment_tasks_path(equipment), params: { task: { title: "X", due_on: "2026-11-16" } }
        expect(response).to have_http_status(:not_found)
        delete equipment_path(equipment)
        expect(response).to have_http_status(:not_found)
        expect(equipment.reload.name).not_to eq("X")
        expect(equipment.tasks).to be_empty
      end
    end

    it "forbids a guest to add equipment, and lists only what is opened to them" do
      create(:equipment, household:, name: "Piscine")
      sign_in(create(:household_member, household:, role: :guest).user)

      get equipment_index_path
      expect(response.body).not_to include("Piscine")
      get new_equipment_path
      expect(response).to have_http_status(:forbidden)
      post equipment_index_path, params: { equipment: { kind: "pool" } }
      expect(response).to have_http_status(:forbidden)
      expect(Equipment.count).to eq(1)
    end
  end
end
