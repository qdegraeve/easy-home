module Households
  # Saves the situation of the house: the address picked in the autocomplete and the time zone (ADR 0033). The
  # altitude is recomputed when the position changes; otherwise an altitude typed by hand is kept.
  class Update
    include Dry::Monads[:result]

    def call(household:, params:)
      household.assign_attributes(
        address: params[:address].presence,
        latitude: params[:latitude].presence,
        longitude: params[:longitude].presence,
        altitude_m: params[:altitude_m].presence,
        time_zone: params[:time_zone].presence || household.time_zone
      )
      household.assign_attributes(latitude: nil, longitude: nil, altitude_m: nil) if household.address.nil?
      household.altitude_m = fetch_altitude(household) if household.located? && position_changed?(household)

      household.save ? Success(household) : Failure[:invalid, household]
    end

    private

    def position_changed?(household)
      household.latitude_changed? || household.longitude_changed?
    end

    def fetch_altitude(household)
      Geo.elevation.altitude(latitude: household.latitude, longitude: household.longitude)
    end
  end
end
