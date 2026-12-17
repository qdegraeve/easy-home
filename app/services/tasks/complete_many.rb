module Tasks
  # Marks several occurrences as done in one gesture ("Arroser · 4"). Each one goes through Tasks::Complete on its own:
  # an occurrence already done (double tap, another member of the household) is skipped and does not prevent the
  # others. Fails only when nothing could be done. done_on: done another day ("Arrosé hier"), each one then done if
  # its own days allow it (TaskOccurrence#done_on_days), the recurrence of each going on from that day.
  class CompleteMany
    include Dry::Monads[:result]

    def call(occurrences:, user:, done_on: nil)
      completed = occurrences.filter_map do |occurrence|
        Tasks::Complete.new.call(occurrence:, user:, done_on:).value_or(nil)
      end

      completed.any? ? Success(completed) : Failure[:nothing_done]
    end
  end
end
