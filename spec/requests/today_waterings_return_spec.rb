require "rails_helper"

# The detail of a watering line ("Arroser · 3") shows the plants of that line, and "Tout arroser" or the detail come
# back to the page of the line (what is late, a day), never to another site.
RSpec.describe "Watering lines", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 18:30")) { example.run } }

  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }

  def plant(name, watered)
    create(:plant, :watered, household:, name:, interval_days: 3, last_watered_at: Time.zone.parse(watered))
  end

  before do
    plant("Basilic", "2026-11-12 08:00")
    plant("Menthe", "2026-11-12 08:00")
    plant("Aloe", "2026-11-13 08:00")
    plant("Cactus", "2026-11-13 08:00")
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  it "details only the plants of the line it was opened from, with the way back" do
    get agenda_late_path
    link = response.parsed_body.at_css("section[aria-labelledby=late] a[href^='#{today_watering_path}']")["href"]

    get link

    page = response.parsed_body
    expect(page.css("label").map { |label| label.text.squish[/\A\S+/] }).to contain_exactly("Basilic", "Menthe")
    expect(page.at_css("input[name=return_to]")["value"]).to eq(agenda_late_path)
  end

  it "comes back to the page of the line after watering, or to the agenda for anything else" do
    ids = household.tasks.map { |task| task.pending_occurrence.id }

    post task_occurrences_batch_completion_path, params: { occurrence_ids: ids.first(1), return_to: agenda_late_path }

    expect(response).to redirect_to(agenda_late_path)

    post task_occurrences_batch_completion_path,
         params: { occurrence_ids: ids.last(1), return_to: "//evil.example.com/" }

    expect(response).to redirect_to(today_path)
  end
end
