require "rails_helper"

RSpec.describe Places::Google do
  subject(:google) { described_class.new(api_key: "test-key") }

  let(:autocomplete_url) { "https://places.googleapis.com/v1/places:autocomplete" }
  let(:session_token) { "0b7e4a52-0c1e-4b5e-9a39-1f6d5f7c9a10" }

  describe "#enabled?" do
    it "is enabled with a key" do
      expect(google).to be_enabled
    end

    it "is disabled without a key" do
      expect(described_class.new(api_key: nil)).not_to be_enabled
      expect(described_class.new(api_key: "")).not_to be_enabled
    end
  end

  describe "#suggest" do
    let(:response_body) do
      {
        suggestions: [
          {
            placePrediction: {
              placeId: "ChIJexample1",
              text: { text: "Snack Chez Lulu, Saint-Denis" },
              structuredFormat: { mainText: { text: "Snack Chez Lulu" }, secondaryText: { text: "Saint-Denis" } }
            }
          },
          { queryPrediction: { text: { text: "chez lulu" } } }
        ]
      }
    end

    it "posts the query with the session token, language, region and key, and returns the suggestions" do
      stub = stub_request(:post, autocomplete_url)
        .with(
          headers: { "X-Goog-Api-Key" => "test-key", "Content-Type" => "application/json" },
          body: { input: "chez lulu", sessionToken: session_token, languageCode: "fr", regionCode: "RE" }.to_json
        )
        .to_return(status: 200, body: response_body.to_json)

      suggestions = google.suggest(query: "chez lulu", session_token:)

      expect(stub).to have_been_requested
      expect(suggestions).to eq(
        [ Places::Suggestion.new(place_id: "ChIJexample1", name: "Snack Chez Lulu", secondary_text: "Saint-Denis") ]
      )
    end

    it "biases the results towards the position of the house" do
      stub = stub_request(:post, autocomplete_url)
        .with { |request| JSON.parse(request.body).fetch("locationBias") == bias }
        .to_return(status: 200, body: { suggestions: [] }.to_json)

      google.suggest(query: "chez lulu", session_token:, latitude: BigDecimal("-20.9"), longitude: BigDecimal("55.45"))

      expect(stub).to have_been_requested
    end

    it "returns an empty list when Google errors, without logging the query or the key" do
      stub_request(:post, autocomplete_url).to_return(status: 403, body: "chez lulu test-key")
      allow(Rails.logger).to receive(:warn)

      expect(google.suggest(query: "chez lulu", session_token:)).to eq([])
      expect(Rails.logger).to have_received(:warn).with("[Places::Google] HTTP 403")
    end

    it "returns an empty list on a timeout, without logging the query" do
      stub_request(:post, autocomplete_url).to_timeout
      allow(Rails.logger).to receive(:warn)

      expect(google.suggest(query: "chez lulu", session_token:)).to eq([])
      expect(Rails.logger).to have_received(:warn).with(satisfy { |message| message.exclude?("chez lulu") })
    end

    it "returns an empty list on an unreadable answer" do
      stub_request(:post, autocomplete_url).to_return(status: 200, body: "<html>")

      expect(google.suggest(query: "chez lulu", session_token:)).to eq([])
    end

    def bias
      { "circle" => { "center" => { "latitude" => -20.9, "longitude" => 55.45 }, "radius" => 30_000.0 } }
    end
  end

  describe "#details" do
    let(:details_url) { %r{\Ahttps://places\.googleapis\.com/v1/places/ChIJexample1\?} }
    let(:response_body) do
      {
        id: "ChIJexample1",
        displayName: { text: "Snack Chez Lulu", languageCode: "fr" },
        formattedAddress: "12 Rue des Exemples, 97400 Ville-Exemple",
        nationalPhoneNumber: "0262 12 34 56",
        websiteUri: "https://example.com/lulu",
        types: [ "meal_takeaway", "restaurant", "food", "establishment" ]
      }
    end

    it "gets the place with the field mask, the session token and the key, and returns its fields" do
      stub = stub_request(:get, details_url)
        .with(
          query: { sessionToken: session_token, languageCode: "fr", regionCode: "RE" },
          headers: {
            "X-Goog-Api-Key" => "test-key",
            "X-Goog-FieldMask" => "id,displayName,formattedAddress,nationalPhoneNumber,websiteUri,types"
          }
        )
        .to_return(status: 200, body: response_body.to_json)

      place = google.details(place_id: "ChIJexample1", session_token:)

      expect(stub).to have_been_requested
      expect(place).to eq(
        Places::Place.new(
          name: "Snack Chez Lulu",
          phone: "0262 12 34 56",
          address: "12 Rue des Exemples, 97400 Ville-Exemple",
          url: "https://example.com/lulu",
          category: "restaurants"
        )
      )
    end

    it "leaves the missing fields empty" do
      stub_request(:get, details_url).to_return(status: 200, body: { displayName: { text: "Dr Payet" } }.to_json)

      place = google.details(place_id: "ChIJexample1", session_token:)

      expect(place).to have_attributes(name: "Dr Payet", phone: "", address: "", url: "", category: "other")
    end

    it "returns nil when Google errors, times out or answers without a name" do
      stub_request(:get, details_url).to_return(status: 500).then.to_timeout.then.to_return(status: 200, body: "{}")

      expect(google.details(place_id: "ChIJexample1", session_token:)).to be_nil
      expect(google.details(place_id: "ChIJexample1", session_token:)).to be_nil
      expect(google.details(place_id: "ChIJexample1", session_token:)).to be_nil
    end
  end

  describe "#category_for" do
    {
      [ "meal_takeaway", "restaurant" ] => "restaurants",
      [ "cafe", "food" ] => "restaurants",
      [ "pharmacy", "health", "store" ] => "health",
      [ "veterinary_care" ] => "health",
      [ "electrician", "establishment" ] => "repairs",
      [ "car_repair" ] => "repairs",
      [ "supermarket", "food" ] => "shops",
      [ "hardware_store", "store" ] => "shops",
      [ "bank", "finance" ] => "services",
      [ "post_office" ] => "services",
      [ "museum", "establishment" ] => "other",
      [] => "other"
    }.each do |types, category|
      it "maps #{types.inspect} to #{category}" do
        expect(google.category_for(types)).to eq(category)
      end
    end

    it "only maps to keys of the catalogue" do
      keys = Catalogue.contact_category_keys

      expect(described_class::CATEGORIES_BY_TYPE.values.uniq - keys).to be_empty
    end
  end
end
