require "rails_helper"

# The lines at the top of Aujourd'hui for the other followed households with something to do (ADR 0033).
RSpec.describe "Home, the other households", type: :request do
  let(:user) { create(:user) }
  let(:home) { create(:household_member, user:, household: create(:household, name: "Alpha")).household }

  def add_due_tasks(household, count, due_at: Time.current.beginning_of_day)
    count.times do |index|
      task = create(:task, household:, title: "Tâche #{index}", template_key: nil)
      create(:task_occurrence, task:, due_at:)
    end
  end

  def followed_household(name, role: :member, **attributes)
    create(:household_member, user:, role:, household: create(:household, name:), **attributes).household
  end

  def sign_in
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  def lines
    response.parsed_body.css("#other-households li").map { |line| line.text.squish }
  end

  it "says how many tasks are due or late in another household, with a button that switches to it" do
    home
    paul = followed_household("Maison de Paul")
    add_due_tasks(paul, 2)
    add_due_tasks(paul, 1, due_at: 3.days.ago)
    sign_in

    get today_path

    expect(lines).to eq([ "Maison de Paul aussi : 3 tâches aujourd'hui Y aller" ])
    form = response.parsed_body.at_css("#other-households form")
    expect(form["action"]).to eq(household_selection_path(paul))
    expect(form.at_css("input[name=return_to]")["value"]).to eq(today_path)
    expect(form.at_css("button")["aria-label"]).to eq("Y aller : Maison de Paul")
  end

  it "uses the singular for one task" do
    home
    add_due_tasks(followed_household("Maison de Paul"), 1)
    sign_in

    get today_path

    expect(lines).to eq([ "Maison de Paul aussi : 1 tâche aujourd'hui Y aller" ])
  end

  it "shows at most three lines, in the order of the names, without the active household nor a quiet one" do
    home
    add_due_tasks(home, 1)
    [ "Delta", "Charlie", "Bravo", "Écho" ].each { |name| add_due_tasks(followed_household(name), 1) }
    followed_household("Calme")
    sign_in

    get today_path

    expect(lines.map { |line| line.split(" aussi").first }).to eq([ "Bravo", "Charlie", "Delta" ])
  end

  it "asks the database once for all the households" do
    home
    3.times { |index| add_due_tasks(followed_household("Foyer #{index}"), 2) }
    sign_in

    counting = []
    callback = lambda do |_name, _start, _finish, _id, payload|
      counting << payload[:sql] if payload[:sql].include?("GROUP BY") && payload[:sql].include?("household_id")
    end
    ActiveSupport::Notifications.subscribed(callback, "sql.active_record") { get today_path }

    expect(counting.size).to eq(1)
  end

  it "shows nothing with a single household" do
    add_due_tasks(home, 2)
    sign_in

    get today_path

    expect(response.parsed_body.at_css("#other-households")).to be_nil
  end

  it "does not count a household whose notifications are off" do
    home
    silent = followed_household("Maison de Paul", digest: false)
    add_due_tasks(silent, 2)
    sign_in

    get today_path

    expect(response.parsed_body.at_css("#other-households")).to be_nil
  end

  it "does not count the tasks of a guest outside their period" do
    home
    paul = followed_household(
      "Maison de Paul",
      role: :guest,
      guest_full_access: true,
      access_starts_on: Time.zone.today - 30,
      access_ends_on: Time.zone.today - 1
    )
    add_due_tasks(paul, 2)
    sign_in

    get today_path

    expect(response.parsed_body.at_css("#other-households")).to be_nil
  end

  it "counts a guest only the tasks opened to them, during their period" do
    home
    paul = followed_household("Maison de Paul", role: :guest, access_ends_on: Time.zone.today + 5)
    ficus = create(:plant, :watered, household: paul, name: "Ficus", interval_days: 1, last_watered_at: 1.day.ago)
    add_due_tasks(paul, 2)
    guest = paul.members.find_by!(user:)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}" ] })
    sign_in

    get today_path

    expect(lines).to eq([ "Maison de Paul aussi : 1 tâche aujourd'hui Y aller" ])
  end
end
