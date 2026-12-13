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
    entries = @calendar.call(household_ids:, from: day, to: day, today:).fetch(day, [])
    preload_subjects(entries)
    by_kind = entries.group_by(&:kind)
    # What is due is done from today or what is late; a day ahead only says it is planned (it may have been done
    # early today: "Fait" again would be refused).
    ahead = day > today
    Day.new(
      date: day,
      due: ahead ? [] : by_kind.fetch(:due, []).map(&:occurrence),
      done: by_kind.fetch(:done, []).map(&:occurrence).sort_by { |occurrence| -occurrence.completed_at.to_i },
      not_done: by_kind.values_at(:missed, :postponed).compact.flatten.map(&:occurrence),
      planned: by_kind.values_at(*(ahead ? %i[due planned probable] : %i[planned probable])).compact.flatten
    )
  end

  private

  # Loaded at once: the places of the plants to water ("Terrasse 2 · salon 1" on the watering line), and the faces
  # of the plants and equipment, for the tiles of their tasks.
  def preload_subjects(entries)
    subjects = entries.filter_map { |entry| entry.task.subject }.uniq
    plants, equipment = subjects.grep(Plant), subjects.grep(Equipment)
    ActiveRecord::Associations::Preloader.new(records: plants, associations: [ :location, Photo::FACE_INCLUDES ]).call
    ActiveRecord::Associations::Preloader.new(records: equipment, associations: { photos: { image_attachment: :blob } })
      .call
  end
end
