require "rails_helper"

# Photos go through a Cloudflare tunnel to the home server: once seen, the phone and Cloudflare keep them (ADR 0011).
RSpec.describe "Photo caching", type: :request do
  let(:household) { create(:household) }
  let(:user) { create(:household_member, household:, role: :member).user }
  let(:plant) { create(:plant, :watered, household:) }

  it "serves a thumbnail at a permanent address, cacheable forever by the phone and by Cloudflare" do
    create(:photo, plant:)
    post session_path, params: { email: user.email, password: "passwordpassword" }

    get plant_path(plant, tab: "photos")
    src = response.parsed_body.at_css("img[src*='/representations/']")["src"]
    expect(src).to include("/rails/active_storage/representations/proxy/")

    get src
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("image/png")
    expect(response.headers["Cache-Control"]).to include("public", "immutable")
    expect(response.headers["Set-Cookie"]).to be_nil
  end
end
