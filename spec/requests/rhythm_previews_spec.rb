require "rails_helper"

RSpec.describe "Rhythm previews", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, :with_household) }

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  it "shows the rhythm as typed and its next dates in its frame" do
    sign_in(user)

    get rhythm_preview_path, params: {
      task: { recurrence_type: "fixed", due_on: "2026-11-16", interval: "1", unit: "weeks", weekdays: [ "", "1", "3" ],
              title: "ignored" }
    }

    expect(response).to have_http_status(:ok)
    frame = response.parsed_body.at_css("turbo-frame#rhythm_preview")
    expect(frame.text.squish).to eq(
      "Chaque semaine, le lundi et mercredi Prochaines fois : lun 16 nov., mer 18 nov. et lun 23 nov."
    )
  end

  it "shows an empty frame for an incomplete rhythm" do
    sign_in(user)

    get rhythm_preview_path, params: { task: { recurrence_type: "sliding", interval: "", unit: "days" } }

    expect(response.parsed_body.at_css("turbo-frame#rhythm_preview").text.squish).to be_empty
  end

  it "shows an empty frame for a one-off task: its date field says it all" do
    sign_in(user)

    get rhythm_preview_path, params: { task: { recurrence_type: "once", due_on: "2026-11-16" } }

    expect(response.parsed_body.at_css("turbo-frame#rhythm_preview").text.squish).to be_empty
  end

  it "shows an empty frame for odd params, never an error" do
    sign_in(user)

    [ { task: "x" }, { task: { recurrence_type: "once", due_on: "2026-02-31" } },
      { task: { recurrence_type: "sliding", due_on: "2026-11-16", interval: "abc", unit: "days" } },
      { task: { recurrence_type: "fixed", due_on: "2026-11-16", interval: "1", unit: "weeks", weekdays: [ "9" ] } } ]
      .each do |params|
        get(rhythm_preview_path, params:)

        expect(response).to have_http_status(:ok), params.to_s
        expect(response.parsed_body.at_css("turbo-frame#rhythm_preview").text.squish).to be_empty, params.to_s
      end
  end

  it "starts from the open date of a task edited, with the day it keeps, and ignores a task of another household" do
    sign_in(user)
    task = Tasks::Add.new.call(
      household: user.households.first,
      params: { title: "Compteur", recurrence_type: "fixed", due_on: "2026-10-31", interval: "1", unit: "months" }
    ).value!
    other = create(:task, household: create(:household), recurrence_type: "fixed",
                          recurrence_config: { "anchor_on" => "2026-10-31", "interval" => 1, "unit" => "months" })
    params = { task: { recurrence_type: "fixed", due_on: "2026-11-30", interval: "1", unit: "months" } }

    get(rhythm_preview_path(task_id: task.id), params:)
    expect(response.parsed_body.text.squish)
      .to include("Chaque mois, le 31", "lun 30 nov., jeu 31 déc. et dim 31 jan.")

    get(rhythm_preview_path(task_id: other.id), params:)
    expect(response.parsed_body.text.squish).to include("Chaque mois, le 30")
  end

  it "asks to sign in first" do
    get rhythm_preview_path

    expect(response).to redirect_to(new_session_path)
  end
end
