module Recurrence
  # A single occurrence on due_on. Once done, there is none left.
  class Once
    attr_reader :due_on

    def initialize(due_on:)
      raise InvalidConfig, "due_on must be a Date, got #{due_on.inspect}" unless due_on.is_a?(Date)

      @due_on = due_on
    end

    def next_due_on(last_completed_on:, last_due_on: nil, not_before: nil) # rubocop:disable Lint/UnusedMethodArgument
      due_on if last_completed_on.nil?
    end

    def dates_between(from:, to:, first_on:)
      (from..to).cover?(first_on) ? [ first_on ] : []
    end

    def period_days
      nil
    end

    def dated?
      true
    end
  end
end
