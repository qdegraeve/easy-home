require "rails_helper"

# The sheets (a plant, an equipment, a task of the house) on a computer: the list they come from beside them
# (Ui::SplitComponent), all their parts at once.
RSpec.describe "Sheets", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }

  def sign_in
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  def expect_list_beside(path, links)
    get path

    page = response.parsed_body
    expect(page.css("aside a").map { |link| link["href"] }).to eq(links), path
    expect(page.css("aside a[aria-current=page]").map { |link| link["href"] }).to eq([ path ])
  end

  it "shows the list beside a plant, an equipment and a task of the house, the one shown marked, not a plant's task" do
    aloe = create(:plant, household:, name: "Aloe")
    monstera = create(:plant, :watered, household:, name: "Monstera")
    create(:plant, household:, name: "Cactus", archived_at: 1.day.ago)
    vacuum, dishwasher = [ "Aspirateur", "Lave-vaisselle" ].map { |name| create(:equipment, household:, name:) }
    bins = create(:task, household:, title: "Sortir la poubelle jaune", template_key: nil)
    create(:task_occurrence, task: bins)
    salt = create(:task, household:, title: "Sel", template_key: nil, recurrence_type: :on_demand,
                         recurrence_config: {})
    sign_in

    expect_list_beside(plant_path(monstera), [ plant_path(aloe), plant_path(monstera) ])
    expect_list_beside(equipment_path(dishwasher), [ equipment_path(vacuum), equipment_path(dishwasher) ])
    expect_list_beside(task_path(bins), [ task_path(bins), task_path(salt) ])

    get task_path(monstera.watering_task)
    expect(response.parsed_body.at_css("aside")).to be_nil
  end

  it "has all the parts of a sheet for a computer, the other tabs hidden on a phone; only the tab in the Android app" do
    dishwasher = create(:equipment, household:, kind: "dishwasher", name: "Lave-vaisselle")
    sign_in

    get equipment_path(dishwasher, tab: "history")
    page = response.parsed_body
    parts = [ "#care", "#photos", "#comments", "#history" ].to_h { |id| [ id, page.at_css(id).parent["class"] ] }
    expect(parts.transform_values { |classes| classes.include?("hidden lg:block") })
      .to eq("#care" => true, "#photos" => true, "#comments" => true, "#history" => false)
    tabs = page.at_css("nav[aria-label='Parties de l\\'équipement']")
    expect(tabs["class"]).to include("lg:hidden")
    expect(tabs.css("a").map { |tab| tab.text.squish }).to eq([ "Entretien", "Photos", "Échanges", "Historique" ])
    expect(tabs.at_css("a[aria-current=page]").text.squish).to eq("Historique")

    get equipment_path(dishwasher, tab: "history"),
        headers: { "User-Agent" => "Hotwire Native Android; Turbo Native Android" }
    page = response.parsed_body
    expect([ "#care", "#photos", "#comments", "#history" ].select { |id| page.at_css(id) }).to eq([ "#history" ])
  end
end
