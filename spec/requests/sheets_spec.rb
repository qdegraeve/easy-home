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
    page = Nokogiri::HTML(response.body)
    aggregate_failures do
      parts = [ "#tasks", "#history", "#photos" ].to_h do |id|
        [ id, page.at_css(id).ancestors("div").find { |div| div["class"].to_s.include?("space-y-6") }["class"] ]
      end
      expect(parts).to eq(
        "#tasks" => "space-y-6 hidden lg:block",
        "#history" => "space-y-6",
        "#photos" => "space-y-6 hidden lg:block lg:col-span-full"
      )
      expect(page.at_css("nav[aria-label='Parties de l\\'équipement']").parent["class"]).to eq("lg:hidden")
    end

    get equipment_path(dishwasher, tab: "history"),
        headers: { "User-Agent" => "Hotwire Native Android; Turbo Native Android" }
    page = Nokogiri::HTML(response.body)
    expect([ "#tasks", "#history", "#photos" ].select { |id| page.at_css(id) }).to eq([ "#history" ])
  end
end
