# Fake Google Places adapter, injected by default in every spec (ADR 0030). Disabled unless a spec turns it on, as in
# an environment without a key; it can be told to fail, and records the calls so a spec can check the session token
# and what was typed.
class FakePlaces
  PLACES = {
    "place-lulu" => {
      suggestion: Places::Suggestion.new(
        place_id: "place-lulu",
        name: "Snack Chez Lulu",
        secondary_text: "Saint-Denis"
      ),
      place: Places::Place.new(
        name: "Snack Chez Lulu",
        phone: "0262 12 34 56",
        address: "12 Rue des Exemples, 97400 Ville-Exemple",
        url: "https://example.com/lulu",
        category: "restaurants"
      )
    },
    "place-payet" => {
      suggestion: Places::Suggestion.new(place_id: "place-payet", name: "Dr Payet", secondary_text: "Saint-Pierre"),
      place: Places::Place.new(
        name: "Dr Payet",
        phone: "0262 65 43 21",
        address: "3 Rue des Exemples, 97410 Autre-Exemple",
        url: "",
        category: "health"
      )
    }
  }.freeze

  attr_accessor :enabled, :failing
  attr_reader :suggest_calls, :details_calls

  def initialize(enabled: false)
    @enabled = enabled
    @suggest_calls = []
    @details_calls = []
  end

  def enabled?
    enabled
  end

  def suggest(query:, session_token:, latitude: nil, longitude: nil)
    @suggest_calls << { query:, session_token:, latitude:, longitude: }
    words = query.downcase.split
    PLACES.values.map { |entry| entry[:suggestion] }.select do |suggestion|
      words.all? { |word| suggestion.name.downcase.include?(word) }
    end
  end

  def details(place_id:, session_token:)
    @details_calls << { place_id:, session_token: }
    return if failing

    PLACES.fetch(place_id, {})[:place]
  end
end

RSpec.configure do |config|
  config.before do
    Places.client = FakePlaces.new
  end

  config.after do
    Places.client = nil
  end
end
