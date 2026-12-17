require "net/http"

module Places
  # Google Places API (New), called from the server so the key never reaches the page (ADR 0030): Autocomplete while
  # typing, then Place Details of the chosen place, both under one session token (a search ended by a choice only
  # bills the details). Any failure degrades to an empty list or nil, and is logged without what was typed.
  class Google
    AUTOCOMPLETE_URL = URI("https://places.googleapis.com/v1/places:autocomplete")
    DETAILS_URL = "https://places.googleapis.com/v1/places/".freeze
    DETAILS_FIELDS = "id,displayName,formattedAddress,nationalPhoneNumber,websiteUri,types".freeze
    LANGUAGE = "fr".freeze
    REGION = "RE".freeze
    BIAS_RADIUS_METERS = 30_000.0
    TIMEOUT_SECONDS = 3

    # Google type => key of the catalogue (contact_categories), first type of the place that is known wins. Any type
    # ending in "_store" is a shop. Types too generic to say anything (establishment, food, health) are not listed.
    CATEGORIES_BY_TYPE = {
      "restaurant" => "restaurants",
      "cafe" => "restaurants",
      "bar" => "restaurants",
      "bakery" => "restaurants",
      "meal_takeaway" => "restaurants",
      "doctor" => "health",
      "dentist" => "health",
      "pharmacy" => "health",
      "hospital" => "health",
      "physiotherapist" => "health",
      "veterinary_care" => "health",
      "electrician" => "repairs",
      "plumber" => "repairs",
      "locksmith" => "repairs",
      "painter" => "repairs",
      "roofing_contractor" => "repairs",
      "car_repair" => "repairs",
      "supermarket" => "shops",
      "store" => "shops",
      "shopping_mall" => "shops",
      "bank" => "services",
      "post_office" => "services",
      "insurance_agency" => "services",
      "lawyer" => "services",
      "accounting" => "services",
      "real_estate_agency" => "services",
      "travel_agency" => "services"
    }.freeze

    def initialize(api_key: Rails.application.credentials.dig(:google_places, :api_key))
      @api_key = api_key
    end

    def enabled?
      @api_key.present?
    end

    # Returns a list of Places::Suggestion, empty when the service is down or answers badly.
    def suggest(query:, session_token:, latitude: nil, longitude: nil)
      body = autocomplete_body(query:, session_token:, latitude:, longitude:)
      response = request(Net::HTTP::Post.new(AUTOCOMPLETE_URL, headers).tap { |post| post.body = body.to_json })
      return [] unless response

      json = JSON.parse(response.body)
      entries = json.is_a?(Hash) ? Array(json["suggestions"]) : []
      entries.filter_map { |entry| suggestion(entry["placePrediction"]) if entry.is_a?(Hash) }
    rescue JSON::ParserError, TypeError => error
      log_failure(error)
      []
    end

    # Returns a Places::Place, nil when the service is down or answers badly.
    def details(place_id:, session_token:)
      uri = URI("#{DETAILS_URL}#{ERB::Util.url_encode(place_id)}")
      uri.query = URI.encode_www_form(sessionToken: session_token, languageCode: LANGUAGE, regionCode: REGION)
      response = request(Net::HTTP::Get.new(uri, headers.merge("X-Goog-FieldMask" => DETAILS_FIELDS)))
      return unless response

      place(JSON.parse(response.body))
    rescue JSON::ParserError, TypeError => error
      log_failure(error)
      nil
    end

    # A catalogue key from the types of a place; "other" when none is known.
    def category_for(types)
      Array(types).each do |type|
        return CATEGORIES_BY_TYPE.fetch(type) if CATEGORIES_BY_TYPE.key?(type)
        return "shops" if type.end_with?("_store")
      end

      "other"
    end

    private

    def headers
      { "Content-Type" => "application/json", "X-Goog-Api-Key" => @api_key }
    end

    def autocomplete_body(query:, session_token:, latitude:, longitude:)
      body = { input: query, sessionToken: session_token, languageCode: LANGUAGE, regionCode: REGION }
      return body unless latitude && longitude

      center = { latitude: latitude.to_f, longitude: longitude.to_f }
      body.merge(locationBias: { circle: { center:, radius: BIAS_RADIUS_METERS } })
    end

    # The successful response, nil (logged) otherwise. Never logs the query, the place or the key.
    def request(http_request)
      uri = http_request.uri
      response = Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: true,
        open_timeout: TIMEOUT_SECONDS,
        read_timeout: TIMEOUT_SECONDS
      ) { |http| http.request(http_request) }
      return response if response.is_a?(Net::HTTPSuccess)

      Rails.logger.warn("[Places::Google] HTTP #{response.code}")
      nil
    # External service: any network or protocol failure degrades to "no answer".
    rescue SocketError, SystemCallError, IOError, Timeout::Error, OpenSSL::SSL::SSLError, Net::ProtocolError => error
      log_failure(error)
      nil
    end

    def suggestion(prediction)
      return unless prediction.is_a?(Hash)

      place_id = prediction["placeId"]
      name = prediction.dig("structuredFormat", "mainText", "text") || prediction.dig("text", "text")
      return unless place_id.present? && name.present?

      Suggestion.new(
        place_id:,
        name:,
        secondary_text: prediction.dig("structuredFormat", "secondaryText", "text").to_s
      )
    end

    def place(json)
      return unless json.is_a?(Hash)

      name = json.dig("displayName", "text")
      return unless name.present?

      Place.new(
        name:,
        phone: json["nationalPhoneNumber"].to_s,
        address: json["formattedAddress"].to_s,
        url: json["websiteUri"].to_s,
        category: category_for(json["types"])
      )
    end

    def log_failure(error)
      Rails.logger.warn("[Places::Google] #{error.class}")
    end
  end
end
