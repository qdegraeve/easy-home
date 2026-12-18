module Households
  class Create
    include Dry::Monads[:result]

    def call(user:, params:)
      household = Household.new(name: params[:name])
      # The time zone of the browser (BrowserTimeZoneController), changed later in the settings; the default one when
      # the browser gives none or one unknown here (ADR 0033).
      time_zone = params[:time_zone]
      household.time_zone = time_zone if TZInfo::Timezone.all_identifiers.include?(time_zone)
      return Failure[:invalid, household] unless household.valid?

      ActiveRecord::Base.transaction do
        household.save!
        HouseholdMember.create!(user:, household:, role: :manager)
      end

      Success(household)
    end
  end
end
