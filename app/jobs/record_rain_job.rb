# Recurring (config/recurring.yml), every hour: once the evening has come at a household with an address (RAIN_HOUR,
# in its time zone, ADR 0033), the rain of its day waters or postpones the waterings of the plants outside
# (Plants::RecordRain). The next run before midnight finds the day recorded, or tries again after a failure.
class RecordRainJob < ApplicationJob
  queue_as :default

  RAIN_HOUR = 22

  def perform
    Household.where.not(latitude: nil).where.not(longitude: nil).find_each do |household|
      Time.use_zone(household.time_zone) do
        Plants::RecordRain.new.call(household:) if Time.current.hour >= RAIN_HOUR
      end
    # One household in error must not deprive the others of the rain; it is reported and caught up by the next run.
    rescue StandardError => error
      Rails.error.report(error, context: { household_id: household.id })
    end
  end
end
