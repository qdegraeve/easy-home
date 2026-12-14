# The Place Details calls a household made to Google Places in a month (ADR 0030): what the monthly cap counts.
class PlacesUsage < ApplicationRecord
  belongs_to :household

  validates :month, presence: true
  validates :details_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  class << self
    # Whether the household used up its details of the month: no more lookups until the next one.
    def limit_reached?(household)
      used = where(household:, month: current_month).pick(:details_count).to_i
      used >= Rails.configuration.x.places.monthly_details_limit
    end

    # Counts one call to Google, atomically: two requests at once never lose an increment.
    def record_details_call!(household)
      upsert(
        { household_id: household.id, month: current_month, details_count: 1 },
        unique_by: [ :household_id, :month ],
        on_duplicate: Arel.sql("details_count = places_usages.details_count + 1, updated_at = now()")
      )
    end

    private

    def current_month
      Time.zone.today.beginning_of_month
    end
  end
end
