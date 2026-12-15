module Recipes
  # The timer a step of a recipe asks for: the first duration written in it, in minutes; nil when there is none.
  # "20 min", "20min", "20 minutes", "1 h", "2 heures", "1 h 30", "1h30 min". A word that only starts like a unit
  # ("10 minimum", "2 mini-poivrons") is not a duration.
  module StepTimer
    UNIT_END = "(?![[:alpha:]])".freeze
    MINUTES = "min(?:utes?)?#{UNIT_END}".freeze
    HOURS = "(?:heures?|h)#{UNIT_END}".freeze
    DURATION = /
      (?<![[:alnum:]])
      (?:
        (?<hours>\d+)\s*#{HOURS}(?:\s*(?<rest>\d+)(?:\s*#{MINUTES})?)?
        |
        (?<only_minutes>\d+)\s*#{MINUTES}
      )
    /ix

    def self.minutes(step)
      match = DURATION.match(step.to_s)
      return unless match

      total = match[:only_minutes].to_i + (match[:hours].to_i * 60) + match[:rest].to_i
      total if total.positive?
    end
  end
end
