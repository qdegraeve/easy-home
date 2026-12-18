require "rails_helper"

# Opening a task, a plant or an equipment of another household of the account makes that household the active one
# (ADR 0033).
RSpec.describe "Household context", type: :request do
  let(:user) { create(:user) }
  let!(:case_household) { create(:household_member, user:, household: create(:household, name: "La Case")).household }
  let!(:paul) { create(:household_member, user:, household: create(:household, name: "Maison de Paul")).household }
  let(:prefetch) { { "X-Sec-Purpose" => "prefetch" } }

  before { post session_path, params: { email: user.email, password: "passwordpassword" } }

  def toast
    response.parsed_body.at_css("#toasts")
  end

  # Opens the sheet: the household of the record is active and the toast leads back to the one left.
  def expect_to_follow_household(path, return_path)
    get path

    expect(response).to have_http_status(:ok)
    expect(toast.text.squish).to include("Tu es dans le foyer Maison de Paul.")
    back = toast.at_css("form[action='#{household_selection_path(case_household)}']")
    expect(back.text.squish).to eq("Revenir à La Case")
    expect(back.at_css("input[name=return_to]")["value"]).to eq(return_path)

    get today_path
    expect(response.body).to include("Changer de foyer, foyer actuel : Maison de Paul")
  end

  def expect_not_to_follow_household_on_prefetch(path)
    get path, headers: prefetch
    expect(toast.text).not_to include("Tu es dans le foyer")

    get today_path
    expect(response.body).to include("Changer de foyer, foyer actuel : La Case")
  end

  describe "GET /tasks/:id" do
    let(:task) { create(:task, household: paul, title: "Sortir la poubelle", template_key: nil) }

    it "makes its household active and says so" do
      expect_to_follow_household(task_path(task), house_tasks_path)
    end

    it "does not switch on a prefetch request" do
      expect_not_to_follow_household_on_prefetch(task_path(task))
    end

    it "says nothing for a task of the active household" do
      own_task = create(:task, household: case_household, title: "Vider le filtre", template_key: nil)

      get task_path(own_task)

      expect(toast.text).not_to include("Tu es dans le foyer")
      expect(toast.at_css("form")).to be_nil
    end

    it "stays a 404 for a household out of the account's scope" do
      stranger_task = create(:task, household: create(:household, name: "Étranger"), template_key: nil)

      get task_path(stranger_task)

      expect(response).to have_http_status(:not_found)
    end

    it "does not change the household of a single-household account" do
      other_user = create(:user)
      single = create(:household_member, user: other_user, household: create(:household, name: "Seul")).household
      delete session_path
      post session_path, params: { email: other_user.email, password: "passwordpassword" }

      get task_path(create(:task, household: single, template_key: nil))

      expect(toast.text).not_to include("Tu es dans le foyer")
    end
  end

  describe "GET /plants/:id" do
    let(:plant) { create(:plant, :watered, household: paul, name: "Citronnier") }

    it "makes its household active and says so" do
      expect_to_follow_household(plant_path(plant), plants_path)
    end

    it "does not switch on a prefetch request" do
      expect_not_to_follow_household_on_prefetch(plant_path(plant))
    end

    it "says nothing for a plant of the active household" do
      get plant_path(create(:plant, :watered, household: case_household))

      expect(toast.text).not_to include("Tu es dans le foyer")
    end

    it "stays a 404 for a household out of the account's scope" do
      get plant_path(create(:plant, :watered, household: create(:household, name: "Étranger")))

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /equipment/:id" do
    let(:equipment) { create(:equipment, household: paul) }

    it "makes its household active and says so" do
      expect_to_follow_household(equipment_path(equipment), equipment_index_path)
    end

    it "does not switch on a prefetch request" do
      expect_not_to_follow_household_on_prefetch(equipment_path(equipment))
    end

    it "says nothing for an equipment of the active household" do
      get equipment_path(create(:equipment, household: case_household))

      expect(toast.text).not_to include("Tu es dans le foyer")
    end

    it "stays a 404 for a household out of the account's scope" do
      get equipment_path(create(:equipment, household: create(:household, name: "Étranger")))

      expect(response).to have_http_status(:not_found)
    end
  end
end
