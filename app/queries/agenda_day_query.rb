# A day of the agenda (UX review v3): what is due (Fait, Reporter), what was done, missed or postponed, then what is
# planned or probable, from the entries of CalendarQuery. Shown on a page or a modal of its own (AgendaDaysController)
# and, on a computer, in a panel over the week (AgendaWeeksController).
#
#   AgendaDayQuery.new(tasks: policy_scope(Task), occurrences: policy_scope(TaskOccurrence))
#     .call(household_ids: household.id, day: Date.new(2026, 12, 3))
#   => #<data AgendaDayQuery::Day date:, due: [TaskOccurrence], done: [...], not_done: [...], planned: [Entry]>
class AgendaDayQuery
  Day = Data.define(:date, :due, :done, :not_done, :planned) do
    def empty?
      [ due, done, not_done, planned ].all?(&:empty?)
    end
  end

  def initialize(tasks: Task.all, occurrences: TaskOccurrence.all)
    @calendar = CalendarQuery.new(tasks:, occurrences:)
  end

  def call(household_ids:, day:, today: Time.zone.today)
    by_kind = @calendar.call(household_ids:, from: day, to: day, today:).fetch(day, []).group_by(&:kind)
    # What is due is done from today or what is late; a day ahead only says it is planned (it may have been done
    # early today: "Fait" again would be refused).
    ahead = day > today
    Day.new(
      date: day,
      due: ahead ? [] : with_places(by_kind.fetch(:due, []).map(&:occurrence)),
      done: by_kind.fetch(:done, []).map(&:occurrence).sort_by { |occurrence| -occurrence.completed_at.to_i },
      not_done: by_kind.values_at(:missed, :postponed).compact.flatten.map(&:occurrence),
      planned: by_kind.values_at(*(ahead ? %i[due planned probable] : %i[planned probable])).compact.flatten
    )
  end

  private

  # The places of the plants to water ("Terrasse 2 · salon 1" on the watering line), loaded at once.
  def with_places(occurrences)
    plants = occurrences.map { |occurrence| occurrence.task.subject }.grep(Plant)
    ActiveRecord::Associations::Preloader.new(records: plants, associations: :location).call
    occurrences
  end
end
