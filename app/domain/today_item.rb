# A thing to do today, for its poster (wall, Aujourd'hui): one task, or all the waterings together, one gesture. The
# late ones first; in each, what must not be missed, then the waterings, then the rest.
TodayItem = Data.define(:occurrences) do
  def self.list(occurrences, today: Time.zone.today)
    occurrences.partition { |occurrence| occurrence.due_at.to_date < today }.flat_map { |group| items(group) }
  end

  def self.items(occurrences)
    waterings, others = occurrences.partition { |occurrence| occurrence.task.watering? }
    critical, others = others.partition { |occurrence| occurrence.task.critical? }
    [ *critical.map { |occurrence| [ occurrence ] }, waterings, *others.map { |occurrence| [ occurrence ] } ]
      .reject(&:empty?).map { |group| new(occurrences: group) }
  end
  private_class_method :items

  def occurrence
    occurrences.first
  end

  def task
    occurrence.task
  end

  def waterings?
    task.watering?
  end

  # What tells it from the others, whatever waterings it groups.
  def key
    return occurrence.id.to_s unless waterings?

    late? ? "waterings-late" : "waterings-due"
  end

  def late?
    due_on < Time.zone.today
  end

  # The oldest, for waterings together.
  def due_on
    occurrences.map { |occurrence| occurrence.due_at.to_date }.min
  end
end
