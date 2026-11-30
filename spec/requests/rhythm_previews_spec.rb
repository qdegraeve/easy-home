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

  it "asks to sign in first" do
    get rhythm_preview_path

    expect(response).to redirect_to(new_session_path)
  end
end
