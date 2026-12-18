module HouseholdsHelper
  # The time zones of the settings (ADR 0033): those used in a country, "Europe/Paris" shown "Europe/Paris", plus the
  # one of the household if it is another ("UTC").
  def time_zone_choices(household)
    identifiers = (TZInfo::Timezone.all_country_zone_identifiers | [ household.time_zone ]).sort
    identifiers.map { |identifier| [ identifier.tr("_", " "), identifier ] }
  end
end
