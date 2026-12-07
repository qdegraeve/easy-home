require "rails_helper"

# Maison in columns on a computer (HouseColumnsComponent): a list has Maison beside it, its row marked, and a
# breadcrumb; the pages ask Turbo for View Transitions, except in the Android app.
RSpec.describe "Maison in columns", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }

  def sign_in
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  it "shows Maison beside a list, its row marked, and a breadcrumb back to it" do
    create(:plant, :watered, household:, name: "Monstera")
    create(:equipment, household:, kind: "dishwasher", name: "Lave-vaisselle")
    sign_in

    get plants_path

    page = Nokogiri::HTML(response.body)
    aggregate_failures do
      crumbs = page.at_css("nav[aria-label=\"Fil d'Ariane\"]")
      expect(crumbs.css("a").map { |link| [ link.text.strip, link["href"] ] })
        .to eq([ [ "", house_path ], [ "Maison", house_path ] ])
      expect(crumbs.at_css("[aria-current=page]").text).to eq("Plantes")
      expect(page.css("section[aria-labelledby=inventory] a[aria-current=true]").map { |row| row["href"] }).to eq([ plants_path ])
      expect(page.at_css("section[aria-labelledby=inventory] a[href='#{equipment_index_path}']")["aria-current"]).to be_nil
      expect(page.at_css("[data-controller=house-columns]")["data-house-columns-up-url-value"]).to eq(house_path)
      expect(page.at_css("meta[name=view-transition]")["content"]).to eq("same-origin")
    end
  end

  it "shows the plants by location, and their list beside a sheet, the plant marked" do
    monstera = create(:plant, :watered, household:, name: "Monstera")
    create(:plant, household:, name: "Aloe")
    create(:plant, household:, name: "Cactus", archived_at: 1.day.ago)
    sign_in

    get plants_path
    rows = Nokogiri::HTML(response.body).css("section[aria-labelledby=location-none] li .font-medium").map(&:text)
    expect(rows).to eq([ "Aloe", "Monstera" ])

    get plant_path(monstera)
    page = Nokogiri::HTML(response.body)
    aggregate_failures do
      crumbs = page.at_css("nav[aria-label=\"Fil d'Ariane\"]")
      expect(crumbs.css("a").map { |link| link["href"] }).to eq([ plants_path, house_path, plants_path ])
      expect(crumbs.at_css("[aria-current=page]").text).to eq("Monstera")
      column = page.css("aside a[aria-current=page]").map { |link| link["href"] }
      expect(column).to eq([ plant_path(monstera) ])
      expect(page.at_css("[data-house-columns-depth-value='2']")).to be_present
    end
  end

  it "shows the equipment as a table on a computer, and their list beside a sheet, the equipment marked" do
    dishwasher = create(:equipment, household:, kind: "dishwasher", name: "Lave-vaisselle")
    create(:equipment, household:, kind: "dishwasher", name: "Aspirateur")
    sign_in

    get equipment_index_path
    rows = Nokogiri::HTML(response.body).css("table th[scope=row]").map { |cell| cell.text.squish }
    expect(rows).to eq([ "Aspirateur", "Lave-vaisselle" ])

    get equipment_path(dishwasher)
    page = Nokogiri::HTML(response.body)
    aggregate_failures do
      crumbs = page.at_css("nav[aria-label=\"Fil d'Ariane\"]")
      expect(crumbs.css("a").map { |link| link["href"] })
        .to eq([ equipment_index_path, house_path, equipment_index_path ])
      expect(crumbs.at_css("[aria-current=page]").text).to eq("Lave-vaisselle")
      expect(page.css("aside a").map { |link| link.text.squish }).to eq([ "Aspirateur", "Lave-vaisselle" ])
      expect(page.css("aside a[aria-current=page]").map { |link| link["href"] }).to eq([ equipment_path(dishwasher) ])
      expect(page.at_css("[data-house-columns-depth-value='2']")).to be_present
    end
  end

  it "shows the sheet of a task of the house beside the other tasks of the house, not that of a plant" do
    bins = create(:task, household:, title: "Sortir la poubelle jaune", template_key: nil)
    create(:task_occurrence, task: bins)
    pool = create(:task, household:, title: "Nettoyer le filtre", template_key: nil, recurrence_type: :on_demand,
                         recurrence_config: {})
    monstera = create(:plant, :watered, household:, name: "Monstera")
    sign_in

    get task_path(bins)
    page = Nokogiri::HTML(response.body)
    aggregate_failures do
      crumbs = page.at_css("nav[aria-label=\"Fil d'Ariane\"]")
      expect(crumbs.css("a").map { |link| link["href"] }).to eq([ house_tasks_path, house_path, house_tasks_path ])
      expect(crumbs.at_css("[aria-current=page]").text).to eq("Sortir la poubelle jaune")
      expect(page.css("aside a").map { |link| link["href"] }).to eq([ task_path(bins), task_path(pool) ])
      expect(page.css("aside a[aria-current=page]").map { |link| link["href"] }).to eq([ task_path(bins) ])
    end

    get task_path(monstera.watering_task)
    expect(Nokogiri::HTML(response.body).at_css("[data-house-columns]")).to be_nil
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

  it "has each list of Maison in columns" do
    sign_in

    [ equipment_index_path, house_tasks_path, household_infos_path ].each do |path|
      get path

      expect(Nokogiri::HTML(response.body).at_css("[data-house-columns-depth-value='1']")).to be_present, path
    end
  end

  it "asks no transition in the Android app, which moves between its screens natively" do
    sign_in

    get house_path, headers: { "User-Agent" => "Hotwire Native Android; Turbo Native Android" }

    expect(Nokogiri::HTML(response.body).at_css("meta[name=view-transition]")).to be_nil
  end
end
