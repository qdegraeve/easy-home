require "rails_helper"

# Only the built stylesheet is linked: the Tailwind source asks for /assets/tailwindcss (its @import), a 404 on every
# page load.
RSpec.describe "Stylesheets", type: :request do
  it "links the built stylesheet only" do
    get new_session_path

    stylesheets = response.parsed_body.css("link[rel=stylesheet]").map { |link| link["href"] }
    expect(stylesheets).to contain_exactly(a_string_matching(%r{\A/assets/application-\h+\.css\z}))
  end
end
