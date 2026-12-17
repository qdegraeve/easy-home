# The Autocomplete and Place Details calls a household made to Google Places in a month (ADR 0030): what the monthly
# caps count.
class PlacesUsage < ApplicationRecord
  belongs_to :household

  validates :month, presence: true
  validates :details_count, :suggestions_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  INCREMENTS = {
    details_count: "details_count = places_usages.details_count + 1, updated_at = now()",
    suggestions_count: "suggestions_count = places_usages.suggestions_count + 1, updated_at = now()"
  }.freeze

  class << self
    # Whether the household used up its details or its suggestions of the month: no more lookups until the next one.
    def limit_reached?(household)
      details, suggestions = where(household:, month: current_month).pick(:details_count, :suggestions_count)
      limits = Rails.configuration.x.places
      details.to_i >= limits.monthly_details_limit || suggestions.to_i >= limits.monthly_suggestions_limit
    end

    # Counts one call to Google, atomically: two requests at once never lose an increment.
    def record_details_call!(household)
      record_call!(household, :details_count)
    end

    def record_suggestions_call!(household)
      record_call!(household, :suggestions_count)
    end

    private

    def record_call!(household, column)
      upsert(
        { household_id: household.id, month: current_month, column => 1 },
        unique_by: [ :household_id, :month ],
        on_duplicate: Arel.sql(INCREMENTS.fetch(column))
      )
    end

    def current_month
      Time.zone.today.beginning_of_month
    end
  end
end
