require "rails_helper"

# What is typed to find an address goes to Google, not to the log (ADR 0030).
RSpec.describe "Filtered parameters" do
  let(:filter) { ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters) }

  it "filters the search text and the session token of a search, but not a key that only contains a q" do
    filtered = filter.filter("q" => "chez lulu", "session" => "0b7e4a52", "quantity" => "3", "id" => "place-lulu")

    expect(filtered).to eq("q" => "[FILTERED]", "session" => "[FILTERED]", "quantity" => "3", "id" => "place-lulu")
  end
end
