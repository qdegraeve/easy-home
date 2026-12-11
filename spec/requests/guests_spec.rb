require "rails_helper"

# What a guest may reach (ADR 0019): the subjects and tasks opened to them, read only, and doing those tasks.
RSpec.describe "Guests", type: :request do
  let(:household) { create(:household) }
  let!(:manager) { create(:household_member, household:, role: :manager) }
  let(:guest) { create(:household_member, household:, role: :guest) }
  let(:ficus) { create(:plant, :watered, household:, name: "Ficus") }
  let(:orchid) { create(:plant, :watered, household:, name: "Orchidée") }

  before do
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}" ] })
    post session_path, params: { email: guest.user.email, password: "passwordpassword" }
  end

  it "shows an opened plant read only, its task sheet, and lets the guest do it" do
    get plant_path(ficus)
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include(edit_plant_path(ficus), new_plant_task_path(ficus))

    task = ficus.tasks.sole
    get task_path(task)
    expect(response).to have_http_status(:ok)

    post task_occurrence_completion_path(task.pending_occurrence)
    expect(task.occurrences.done.where(completed_by: guest.user)).to exist
  end

  it "finds neither another plant nor its task" do
    get plant_path(orchid)
    expect(response).to have_http_status(:not_found)

    post task_occurrence_completion_path(orchid.tasks.sole.pending_occurrence)
    expect(response).to have_http_status(:not_found)
  end

  it "changes nothing: no edit, no new task, no photo, no analysis, no new plant" do
    patch plant_path(ficus), params: { plant: { name: "Autre" } }
    expect(response).to have_http_status(:forbidden)
    get new_plant_task_path(ficus)
    expect(response).to have_http_status(:forbidden)
    get new_plant_analysis_path(ficus)
    expect(response).to have_http_status(:forbidden)
    get new_plant_path
    expect(response).to have_http_status(:forbidden)
    patch task_path(ficus.tasks.sole), params: { task: { title: "Autre" } }
    expect(response).to have_http_status(:forbidden)
    expect(ficus.reload.name).to eq("Ficus")
  end

  it "lists in the history and on Maison only what is opened" do
    ficus.tasks.sole.occurrences.done.update_all(completed_by_id: manager.user_id)
    orchid

    get history_path
    expect(response.body).to include("Ficus")
    expect(response.body).not_to include("Orchidée")

    get plants_path
    expect(response.body).to include("Ficus")
    expect(response.body).not_to include("Orchidée")
  end

  context "read only (ADR 0024)" do
    before { guest.update!(guest_read_only: true) }

    it "sees the opened plant and its task sheet, without Fait nor Reporter" do
      task = ficus.tasks.sole
      get task_path(task)
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include(
        task_occurrence_completion_path(task.pending_occurrence),
        task_occurrence_postponement_path(task.pending_occurrence)
      )

      get plant_path(ficus)
      expect(response.body).not_to include(task_occurrence_completion_path(task.pending_occurrence))
    end

    it "sees the next task of an equipment in its bar, with neither its button nor the actions of the sheet" do
      pool = create(:equipment, household:, name: "Piscine")
      Tasks::Add.new.call(subject: pool, params: { title: "pH", due_on: 3.days.ago.to_date.iso8601 })
      Members::SetGuestAccess.new.call(
        member: guest,
        params: { subjects: [ "Equipment:#{pool.id}", "Plant:#{ficus.id}" ], read_only: "1" }
      )

      [ equipment_path(pool), plant_path(ficus) ].each do |path|
        get path
        expect(response).to have_http_status(:ok)
        labels = response.parsed_body.css("[aria-label]").map { |element| element["aria-label"] }
        expect(labels.grep(/\A(Modifier|Supprimer|C'est fait|J'ai arrosé|Marquer comme fait)/)).to be_empty, path
      end
      get equipment_path(pool)
      expect(response.parsed_body.at_css("section[aria-labelledby=next-task]").text.squish)
        .to eq("pH prévu il y a 3 j · Une fois")
    end

    it "may neither do, postpone nor undo a task" do
      occurrence = ficus.tasks.sole.pending_occurrence

      post task_occurrence_completion_path(occurrence)
      expect(response).to have_http_status(:forbidden)
      post task_occurrence_postponement_path(occurrence)
      expect(response).to have_http_status(:forbidden)
      post task_occurrences_batch_completion_path, params: { occurrence_ids: [ occurrence.id ] }
      expect(response).to have_http_status(:forbidden)
      expect(occurrence.reload).to be_pending

      done = Tasks::Complete.new.call(occurrence:, user: manager.user).value!
      delete task_occurrence_completion_path(done)
      expect(response).to have_http_status(:forbidden)
      expect(done.reload).to be_done
    end

    it "may neither do a task done when needed nor undo a postponement" do
      Members::SetGuestAccess.new.call(member: guest, params: { full_access: "1", read_only: "1" })
      salt = create(
        :task,
        household:,
        subject: nil,
        template_key: nil,
        recurrence_type: "on_demand",
        recurrence_config: {}
      )
      post task_completion_path(salt)
      expect(response).to have_http_status(:forbidden)

      occurrence = ficus.tasks.sole.pending_occurrence
      Tasks::Postpone.new.call(occurrence:, user: manager.user)
      delete task_occurrence_postponement_path(occurrence)
      expect(response).to have_http_status(:forbidden)
    end
  end

  it "may not manage the members of the household" do
    get members_path
    expect(response).to have_http_status(:forbidden)
  end
end
