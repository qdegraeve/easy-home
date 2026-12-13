require "rails_helper"

# The section lit in the rail of a computer: the one a page belongs to, Réglages for the settings and
# the pages opened from them.
RSpec.describe "Sections", type: :request do
  let(:user) { create(:user, :with_household) }

  before { post session_path, params: { email: user.email, password: "passwordpassword" } }

  def lit_links
    # The sections only: the store chips of the shopping list light their own.
    response.parsed_body.css("a[aria-current]").reject { |link| link.ancestors("nav[aria-label=Magasins]").any? }
      .map { |link| [ link.text.squish, link["aria-current"] ] }
  end

  it "lights a section on its page, and a plant in Plantes" do
    get household_infos_path

    expect(lit_links).to eq([ [ "Infos", "page" ] ])

    get task_path(create(:plant, :watered, household: user.households.sole).watering_task)
    expect(lit_links).to eq([ [ "Plantes", "true" ] ])

    task = create(:task, household: user.households.sole, subject: create(:equipment, household: user.households.sole))
    photo = create(:photo, plant: nil, subject: task.subject, task:)
    get task_photo_path(task, photo)
    expect(lit_links).to eq([ [ "Équipements", "true" ] ])
  end

  it "lights Courses on the shopping list and on the sheet of an article" do
    get shopping_items_path
    expect(lit_links).to eq([ [ "Courses", "page" ] ])

    get edit_shopping_item_path(create(:shopping_item, household: user.households.sole))
    expect(lit_links).to eq([ [ "Courses", "true" ] ])
  end

  it "lights Réglages on the settings, and on a page opened from them" do
    get settings_path
    expect(lit_links).to eq([ [ "Réglages", "page" ] ])

    get edit_notification_settings_path
    expect(lit_links).to eq([ [ "Réglages", "true" ] ])
  end
end
