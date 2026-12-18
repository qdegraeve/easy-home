require "rails_helper"

# Tasks of the house itself (no subject) and the task sheet, for any task.
RSpec.describe "Tasks", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household, name: "Maison") }
  let(:user) { create(:household_member, household:, role: :member).user }
  let(:bins_params) do
    { task: { title: "Sortir la poubelle jaune", recurrence_type: "once", due_on: "2026-11-17",
              instructions: "Bac devant le portail." } }
  end

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  def bins
    Tasks::Add.new.call(household:, params: bins_params[:task]).value!
  end

  it "does a task of another household on the day of that household (ADR 0033)" do
    travel_to(Time.utc(2026, 12, 1, 21, 0)) # 2 December, 1 am at Reunion; 1 December, 10 pm in Paris
    create(:household_member, user:, household: create(:household, name: "Appartement", time_zone: "Europe/Paris"))
    task = create(:task, household:, recurrence_type: :sliding, recurrence_config: { "interval" => 7, "unit" => "days" },
                         template_key: nil)
    create(:task_occurrence, task:, due_on: Date.new(2026, 12, 2))
    sign_in(user) # the current household is "Appartement", in Paris

    post task_occurrence_completion_path(task.pending_occurrence)

    expect(task.occurrences.pending.sole.due_on).to eq(Date.new(2026, 12, 9)) # 7 days after the 2nd, done at Reunion
  end

  it "adds a task of the current household, without subject, and lists it in the house tasks" do
    sign_in(user)

    post tasks_path, params: bins_params

    task = household.tasks.sole
    expect(task).to have_attributes(subject: nil, instructions: "Bac devant le portail.")
    expect(task.pending_occurrence.due_on).to eq(Date.parse("2026-11-17"))
    expect(response).to redirect_to(house_tasks_path)
    follow_redirect!
    expect(response.parsed_body.text.squish).to include("Sortir la poubelle jaune Une fois · demain")
  end

  it "sets a reminder on the due day, said on the row of the house task and on its sheet" do
    sign_in(user)

    post tasks_path, params: { task: bins_params[:task].merge(due_on: "2026-11-16", reminder_time: "19:00") }

    task = household.tasks.sole
    expect(task.reminder_minute).to eq(19 * 60)
    get today_path
    expect(response.parsed_body.text.squish).to include("Sortir la poubelle jaune ce soir 19 h · aujourd'hui")
    get task_path(task)
    expect(response.parsed_body.text.squish).to include("Rappel le jour même à 19 h")

    patch task_path(task), params: { task: { title: task.title, due_on: "2026-11-16", reminder_time: "" } }
    expect(task.reload.reminder_minute).to be_nil
  end

  it "repeats a task every N months after the last time or on a day of the month, and refuses days on fixed dates" do
    sign_in(user)

    post tasks_path, params: { task: { title: "Manœuvrer le groupe de sécurité", recurrence_type: "sliding",
                                       due_on: "2026-11-16", interval: "3", unit: "months" } }
    follow_redirect!
    expect(response.parsed_body.text.squish).to include("Tous les 3 mois · aujourd'hui")
    get edit_task_path(household.tasks.sole)
    expect(response.parsed_body.at_css("select[name='task[unit]'] option[selected]")["value"]).to eq("months")

    post tasks_path, params: { task: { title: "Compteur", recurrence_type: "fixed", due_on: "2026-11-16", interval: "1",
                                       unit: "months" } }
    follow_redirect!
    expect(response.parsed_body.text.squish).to include("Chaque mois, le 16 · aujourd'hui")

    post tasks_path, params: { task: { title: "Saison", recurrence_type: "fixed", due_on: "2026-11-16", interval: "3",
                                       unit: "days" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("pour un jour fixe")
  end

  it "refuses a reminder off the quarter hours" do
    sign_in(user)

    post tasks_path, params: { task: bins_params[:task].merge(reminder_time: "19:07") }

    expect(response).to have_http_status(:unprocessable_content)
    expect(Task.count).to eq(0)
  end

  it "keeps the typed values when the title is missing" do
    sign_in(user)

    post tasks_path, params: { task: bins_params[:task].merge(title: " ") }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Bac devant le portail.")
    expect(Task.count).to eq(0)
  end

  it "shows the sheet with the instructions as plain text, line breaks kept" do
    task = bins
    task.update!(instructions: "<script>alert(1)</script>\nDeuxième ligne")
    sign_in(user)

    get task_path(task)

    expect(response.body).not_to include("<script>alert(1)</script>")
    expect(response.body).to include("&lt;script&gt;alert(1)&lt;/script&gt;\n<br />Deuxième ligne")
    expect(response.parsed_body.text.squish).to include("Tâche de la maison", "Prochaine fois : demain")
  end

  it "draws the sheet of a task in the ink of its section: Maison, Plantes, Équipements" do
    sign_in(user)

    get task_path(bins)

    expect(response.parsed_body.at_css("header[data-ink]")["data-ink"]).to eq("lilac")

    get task_path(create(:plant, :watered, household:).watering_task)
    expect(response.parsed_body.at_css("header[data-ink]")["data-ink"]).to eq("green")

    pool = create(:equipment, household:, kind: "pool")
    get task_path(create(:task, household:, subject: pool, template_key: nil))
    expect(response.parsed_body.at_css("header[data-ink]")["data-ink"]).to eq("sky")
  end

  it "lists only the house tasks of the current household, with neither plants' tasks nor done one-offs" do
    bins
    plant = create(:plant, :watered, household:, name: "Citronnier")
    Tasks::Add.new.call(subject: plant, params: { title: "Tailler", due_on: "2026-11-20" })
    done = Tasks::Add.new.call(household:, params: { title: "Aérer la cave", due_on: "2026-11-16" }).value!
    Tasks::Complete.new.call(occurrence: done.pending_occurrence, user:)
    Tasks::Add.new.call(household: create(:household), params: { title: "Voisin", due_on: "2026-11-16" })
    sign_in(user)

    get house_tasks_path

    text = response.parsed_body.text.squish
    expect(text).to include("Sortir la poubelle jaune")
    expect(text).not_to include("Tailler", "Aérer la cave", "Voisin")
  end

  it "lists what is late first, then what comes, then what is done when needed, each counting its own rows" do
    Tasks::Add.new.call(household:, params: { title: "Purger les radiateurs", due_on: "2026-11-16" })
    travel_to(Time.zone.parse("2026-11-17 10:00"))
    bins
    Tasks::Add.new.call(household:, params: { title: "Déboucher l'évier", recurrence_type: "on_demand" })
    sign_in(user)

    get house_tasks_path

    groups = response.parsed_body.css("section[aria-labelledby^=house-]").map { |group| group.text.squish }
    expect(groups).to match([
      a_string_starting_with("En retard · 1 Purger les radiateurs"),
      a_string_starting_with("À venir · 1 Sortir la poubelle jaune"),
      a_string_starting_with("Quand il le faut · 1 Déboucher l'évier")
    ])
  end

  it "offers what to add" do
    sign_in(user)
    get new_house_item_path
    expect(response.parsed_body.text.squish).to include("Une plante", "Une tâche de la maison")
  end

  it "edits a house task back to its sheet, then deletes it back to the house tasks" do
    task = bins
    sign_in(user)

    patch task_path(task), params: { task: { title: "Sortir le bac jaune", due_on: "2026-11-18", instructions: "" } }
    expect(response).to redirect_to(task_path(task))
    expect(task.reload).to have_attributes(title: "Sortir le bac jaune", instructions: nil)

    delete task_path(task)
    expect(response).to redirect_to(house_tasks_path)
    expect(Task.exists?(task.id)).to be(false)
  end

  it "never takes the subject from the body: a task posted to /tasks belongs to the house" do
    other_plant = create(:plant, :watered, household: create(:household))
    sign_in(user)

    post tasks_path, params: bins_params.merge(plant_id: other_plant.id)

    expect(household.tasks.sole.subject).to be_nil
    expect(other_plant.tasks.count).to eq(1)
  end

  it "hides the house tasks from the list once the only one, a one-off, is done" do
    task = bins
    Tasks::Complete.new.call(occurrence: task.pending_occurrence, user:)
    sign_in(user)

    get house_tasks_path
    expect(response.parsed_body.text.squish).to include("Aucune tâche de la maison pour l'instant.")
  end

  describe "the sheet" do
    def picture
      Rack::Test::UploadedFile.new(file_fixture("plant.png"))
    end

    def block_titles
      response.parsed_body.css("main section h2:not(.sr-only)").map { |title| title.text.squish }
    end

    it "keeps four blocks: when with the shopping chip, how with its words and photos, comments, passages" do
      plant = create(:plant, household:)
      pruning = Tasks::Add.new.call(
        subject: plant, params: { title: "Tailler", due_on: "2026-11-16", instructions: "Au-dessus d'un nœud." }
      ).value!
      of_sheet = Photos::Add.new.call(subject: plant, task: pruning, file: picture).value!
      remark = Comments::Add.new.call(author: user, on: pruning, params: { body: "Cochenilles.", photo: picture })
        .value!
      Tasks::Complete.new.call(occurrence: pruning.pending_occurrence, user:)
      sign_in(user)

      get task_path(pruning)

      expect(block_titles).to eq([ "Comment faire", "Échanges", "Son passage" ])
      when_block = response.parsed_body.at_css("section[aria-labelledby=task-when]")
      expect(when_block.at_css("summary").text.squish).to eq("Ajouter aux courses")
      how = response.parsed_body.at_css("section[aria-labelledby=task-how]")
      expect(how.text).to include("Au-dessus d'un nœud.")
      expect(how.css("li a").map { |link| link["href"] }).to eq([ task_photo_path(pruning, of_sheet) ])
      expect(how.at_css("form[action='#{task_photos_path(pruning)}']")).to be_present
      expect(response.parsed_body.at_css("section[aria-labelledby=comments]").to_html)
        .to include(plant_photo_path(plant, remark.photo))
    end

    it "offers to write how to do it while it has neither words nor photos" do
      task = Tasks::Add.new.call(household:, params: { title: "Détartrer", due_on: "2026-11-20" }).value!
      sign_in(user)

      get task_path(task)

      how = response.parsed_body.at_css("section[aria-labelledby=task-how]")
      expect(how.text.squish).to include("Pas encore de « Comment faire ». Écrire comment faire")
    end

    it "notes a task done another day from its sheet: the next date comes from that day" do
      task = Tasks::Add.new.call(household:, params: { title: "Aérer", recurrence_type: "sliding", due_on: "2026-11-16",
                                                       interval: "7", unit: "days" }).value!
      sign_in(user)

      get task_path(task)
      other_day = response.parsed_body.at_css("section[aria-labelledby=task-when] [popover] a")
      expect(other_day["href"]).to eq(new_task_occurrence_completion_path(task.pending_occurrence, from: "sheet"))

      get other_day["href"], headers: { "Turbo-Frame" => "modal" }
      form = response.parsed_body.at_css("turbo-frame#modal form")
      day = form.at_css("input[name=done_on]")
      expect([ day["max"], day["value"], form.at_css("input[name=from]")["value"] ])
        .to eq([ "2026-11-16", "2026-11-15", "sheet" ])

      post task_occurrence_completion_path(task.pending_occurrence), params: { from: "sheet", done_on: "2026-11-14" }

      expect(flash[:notice]).to eq("Aérer noté.")
      expect(task.reload.pending_occurrence.due_on).to eq(Date.new(2026, 11, 21))
    end

    it "says why a day is refused, writing nothing" do
      task = Tasks::Add.new.call(household:, params: { title: "Aérer", due_on: "2026-11-16" }).value!
      sign_in(user)

      { "hier" => "Ce jour n'est pas une date.", "2026-11-17" => "Ce jour n'est pas encore arrivé." }
        .each do |done_on, notice|
        post task_occurrence_completion_path(task.pending_occurrence), params: { from: "sheet", done_on: }

        expect(flash[:notice]).to eq(notice)
      end
      expect(task.occurrences.done).to be_empty
    end

    it "catches up a missed bin from its sheet, whose next collection has no Fait before the evening before" do
      task = Tasks::Add.new.call(household:, params: { title: "Sortir la poubelle grise", recurrence_type: "fixed",
                                                       due_on: "2026-11-18", interval: "1", unit: "weeks",
                                                       weekdays: %w[3 7], critical: "1" }).value!
      missed = task.pending_occurrence
      travel_to(Time.zone.parse("2026-11-19 01:05"))
      Tasks::MarkMissed.new.call
      travel_to(Time.zone.parse("2026-11-19 07:30"))
      sign_in(user)

      get house_tasks_path
      expect(response.body).not_to include("Marquer comme fait : Sortir la poubelle grise")
      get task_path(task)
      expect(response.parsed_body.at_css("#task-catch-up").text.squish).to include("Ratée le mer 18 nov.")
      expect(response.parsed_body.at_css("#task-catch-up input[name=done_on]")["max"]).to eq("2026-11-19")
      expect(response.body).not_to include("Marquer comme fait : Sortir la poubelle grise")

      post task_occurrence_completion_path(missed), params: { from: "sheet", done_on: "2026-11-19" }

      expect(missed.reload).to be_done
      follow_redirect!
      expect(response.parsed_body.at_css("#task-catch-up")).to be_nil
      expect(task.reload.pending_occurrence.due_on).to eq(Date.new(2026, 11, 22))
    end

    it "catches up a missed bin from its day in the agenda" do
      task = Tasks::Add.new.call(household:, params: { title: "Sortir la poubelle grise", recurrence_type: "fixed",
                                                       due_on: "2026-11-18", interval: "1", unit: "weeks",
                                                       weekdays: %w[3 7], critical: "1" }).value!
      missed = task.pending_occurrence
      travel_to(Time.zone.parse("2026-11-19 07:30"))
      Tasks::MarkMissed.new.call
      sign_in(user)

      get agenda_day_path("2026-11-18")
      labels = response.parsed_body.css("main form button").map { |button| button["aria-label"] }.compact
      expect(labels).to eq([ "Je l'ai fait le mer 18 nov. : Sortir la poubelle grise" ])
      post task_occurrence_completion_path(missed), params: { done_on: "2026-11-18" }

      expect(missed.reload).to have_attributes(status: "done", completed_at: Time.zone.parse("2026-11-18 12:00"))
    end

    it "does the task from the sheet and shows it done, in a browser" do
      task = Tasks::Add.new.call(household:, params: { title: "Aérer", recurrence_type: "sliding", due_on: "2026-11-16",
                                                       interval: "7", unit: "days" }).value!
      sign_in(user)

      post task_occurrence_completion_path(task.pending_occurrence), params: { from: "sheet" }

      expect(response).to redirect_to(task_path(task))
      follow_redirect!
      text = response.parsed_body.text.squish
      expect(text).to include("Aérer noté.", "Fait aujourd'hui", "Prochaine fois : dans 7 j")
      expect(response.body).not_to include("Marquer comme fait : Aérer")
    end

    it "is closed after Fait in the Android app, the screen under it showing the toast" do
      task = bins
      sign_in(user)
      app = { "User-Agent" => "Mozilla/5.0 (Linux; Android 17) Hotwire Native Android" }

      post task_occurrence_completion_path(task.pending_occurrence), params: { from: "sheet" }, headers: app

      expect(response).to redirect_to(%r{/resume_historical_location})
      expect(flash[:notice]).to eq("Sortir la poubelle jaune noté.")
    end

    it "deletes the task from its sheet: back to the house tasks, closed in the Android app" do
      task = bins
      other = Tasks::Add.new.call(household:, params: { title: "Aérer", due_on: "2026-11-16" }).value!
      sign_in(user)

      delete_form = "form[action='#{task_path(task)}'][data-turbo-action=replace]"
      get task_path(task)
      expect(response.parsed_body.at_css("#{delete_form} button[aria-label='Supprimer la tâche']")).to be_present
      get edit_task_path(task)
      expect(response.parsed_body.at_css("#{delete_form} button").text).to eq("Supprimer la tâche")
      delete task_path(task), params: { from: "sheet" }
      expect(response).to redirect_to(house_tasks_path)
      expect(Task.exists?(task.id)).to be(false)

      app = { "User-Agent" => "Mozilla/5.0 (Linux; Android 17) Hotwire Native Android" }
      delete task_path(other), params: { from: "sheet" }, headers: app
      expect(response).to redirect_to(%r{/resume_historical_location})
      follow_redirect!
      get house_tasks_path, headers: app # the screen under the sheet, loaded again
      expect(response.parsed_body.text).to include("Tâche « Aérer » supprimée.")
    end

    it "lists its passages, newest first: when, by whom, on time, how late, missed or postponed" do
      ph = create(:task, household:, title: "Mesurer le pH", template_key: nil, recurrence_type: "sliding",
                         recurrence_config: { "interval" => 1, "unit" => "weeks" })
      tom = create(:household_member, household:, user: create(:user, name: "Tom")).user
      { "2026-11-02" => [ :done, "2026-11-02", user ], "2026-11-06" => [ :done, "2026-11-08", tom ],
        "2026-11-10" => [ :missed, "2026-11-11", nil ], "2026-11-12" => [ :postponed, "2026-11-12", user ] }
        .each do |due_on, (status, closed_on, by)|
          ph.occurrences.create!(due_on: Date.parse(due_on), status:, completed_by: by,
                                 completed_at: Date.parse(closed_on).in_time_zone.change(hour: 19))
        end
      sign_in(user)

      get task_path(ph)

      page = response.parsed_body
      expect(page.at_css("#task-passages").text.squish).to eq("Ses 4 derniers passages")
      expect(page.css("section[aria-labelledby=task-passages] li").map { |row| row.text.squish }).to eq([
        "jeu 12 nov. Reporté", "mar 10 nov. Non fait", "T dim 8 nov. par Tom 2 jours de retard",
        "#{user.display_name.first.upcase} lun 2 nov. par toi à temps"
      ])
    end

    it "postpones from the sheet, back to it" do
      task = Tasks::Add.new.call(household:, params: { title: "Aérer", due_on: "2026-11-16" }).value!
      sign_in(user)

      post task_occurrence_postponement_path(task.pending_occurrence), params: { from: "sheet" }

      expect(response).to redirect_to(task_path(task))
      expect(task.reload.pending_occurrence.due_on).to eq(Date.new(2026, 11, 17))
    end

    it "shows a watering without edit nor deletion, the task of an archived plant with its deletion only" do
      plant = create(:plant, :watered, household:, name: "Citronnier")
      pruning = Tasks::Add.new.call(subject: plant, params: { title: "Tailler", due_on: "2026-11-20" }).value!
      sign_in(user)

      get task_path(plant.watering_task)
      expect(response.body).not_to include("Modifier")
      expect(response.body).not_to include("Écrire comment faire")
      expect(response.body).not_to include("Supprimer la tâche")

      Plants::Archive.new.call(plant:)
      get task_path(pruning)
      expect(response.parsed_body.text.squish).to include("Plus d'échéance.")
      expect(response.parsed_body.at_css("button[aria-label='Supprimer la tâche']")).to be_present
      expect(response.body).not_to include("Modifier")
    end
  end

  describe "access denied" do
    let(:task) { bins }

    it "answers 404 to a user of another household on every action, without changing anything" do
      task
      sign_in(create(:user, :with_household))

      get task_path(task)
      expect(response).to have_http_status(:not_found)
      patch task_path(task), params: { task: { title: "X", due_on: "2026-12-01" } }
      expect(response).to have_http_status(:not_found)
      delete task_path(task)
      expect(response).to have_http_status(:not_found)
      expect(task.reload.title).to eq("Sortir la poubelle jaune")
    end

    it "forbids a guest to see, add or list the house tasks not opened to them" do
      task
      sign_in(create(:household_member, household:, role: :guest).user)

      get task_path(task)
      expect(response).to have_http_status(:not_found)
      get new_task_path
      expect(response).to have_http_status(:forbidden)
      post tasks_path, params: bins_params
      expect(response).to have_http_status(:forbidden)
      get house_tasks_path
      expect(response.body).not_to include("Sortir la poubelle jaune")
      get new_house_item_path
      expect(response).to have_http_status(:forbidden)
      expect(Task.count).to eq(1)
    end
  end
end
