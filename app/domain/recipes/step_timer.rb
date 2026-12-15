module Recipes
  # The timer a step of a recipe asks for: the first duration written in it ("laisse mijoter 20 min", "20min",
  # "20 minutes"), in minutes; nil when there is none.
  module StepTimer
    DURATION = /(\d+)\s*min/i

    def self.minutes(step)
      minutes = step.to_s[DURATION, 1].to_i
      minutes if minutes.positive?
    end
  end
end
