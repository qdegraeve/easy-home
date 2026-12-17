module RecipeImport
  # A schema.org duration (ISO 8601: "PT1H30M", "P0DT45M", "PT90M") in minutes, rounded; nil when it is not one. Years
  # and months have no fixed length: such a duration is not read.
  module IsoDuration
    PATTERN = /
      \AP
      (?:(?<weeks>\d+(?:[.,]\d+)?)W)?
      (?:(?<days>\d+(?:[.,]\d+)?)D)?
      (?:T
        (?:(?<hours>\d+(?:[.,]\d+)?)H)?
        (?:(?<minutes>\d+(?:[.,]\d+)?)M)?
        (?:(?<seconds>\d+(?:[.,]\d+)?)S)?
      )?\z
    /xi

    MINUTES_PER_UNIT = { weeks: 10_080, days: 1_440, hours: 60, minutes: 1, seconds: Rational(1, 60) }.freeze

    def self.minutes(value)
      text = value.to_s.strip
      match = PATTERN.match(text)
      return if match.nil? || text.casecmp?("P") || text.match?(/t\z/i)

      MINUTES_PER_UNIT.sum { |unit, factor| number(match[unit]) * factor }.round
    end

    def self.number(text)
      text ? Rational(text.tr(",", ".")) : 0
    end

    private_class_method :number
  end
end
