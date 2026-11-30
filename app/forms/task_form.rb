# Input for a manual task, of a plant (fertilizer, pruning…), an equipment or the house itself (no subject): once on
# a date, every N days, weeks, months or years after the last time, on fixed dates (every N weeks on some days or the
# weekday of "Prochaine fois le", every N months or years on that day), or when needed (no date: the salt of the
# dishwasher). The rhythm can be changed when editing. "À ne pas rater" makes it critical (Task#importance): first in
# the list, in red, no tolerance. "Comment faire" (instructions) is optional, read when doing the task. A suggestion of
# the catalogue (suggestion_key) prefills the form and is kept as the origin of the task.
class TaskForm
  include ActiveModel::Model
  include ActiveModel::Attributes

  KINDS = %w[once sliding fixed on_demand].freeze
  UNITS = { "sliding" => Recurrence::Sliding::UNITS, "fixed" => Recurrence::Fixed::UNITS }.freeze
  ALL_UNITS = Recurrence::Sliding::UNITS.keys.freeze

  attribute :title, :string
  attribute :recurrence_type, :string, default: "once"
  attribute :due_on, :date
  attribute :interval, :integer, default: 1
  attribute :unit, :string, default: "weeks"
  # Days of the week of fixed dates in weeks (ISO, Monday = 1): none for the weekday of "Prochaine fois le".
  attribute :weekdays, default: -> { [] }
  attribute :critical, :boolean, default: false
  attribute :instructions, :string
  attribute :suggestion_key, :string
  # "19:00", or blank for no reminder (the morning digest only); a reminder on the due day (ADR 0017).
  attribute :reminder_time, :string

  validates :title, presence: true, length: { maximum: 100 }
  validates :recurrence_type, inclusion: { in: KINDS }
  validates :due_on, presence: true, unless: :on_demand?
  validates :instructions, length: { maximum: Task::INSTRUCTIONS_MAX }
  validate :interval_must_fit_unit, if: :repeating?
  validate :weekdays_must_be_days, if: :fixed?
  validates :reminder_time, inclusion: { in: ->(_form) { reminder_times } }, allow_blank: true

  def self.reminder_times
    User::DIGEST_MINUTES.map { |minute| ReminderTime.to_field(minute) }
  end

  def self.model_name
    ActiveModel::Name.new(self, nil, "Task")
  end

  def self.from(task)
    recurrence = task.recurrence
    attributes = {
      title: task.title,
      recurrence_type: task.recurrence_type,
      due_on: task.pending_occurrence&.due_at&.to_date || first_day(recurrence),
      critical: task.critical?,
      instructions: task.instructions,
      reminder_time: ReminderTime.to_field(task.reminder_minute)
    }
    attributes.merge!(interval: recurrence.interval, unit: recurrence.unit) if task.sliding? || task.fixed?
    attributes[:weekdays] = task.recurrence_config["weekdays"].to_a if task.fixed?
    new(**attributes)
  end

  # A suggestion of the catalogue, copied into the form (everything stays editable); its first date when it has one.
  def self.from_suggestion(suggestion, today: Time.zone.today)
    rule = suggestion.recurrence
    new(
      title: suggestion.title,
      recurrence_type: rule.fetch("type"),
      due_on: suggestion.first_due_on(today:),
      interval: rule.fetch("interval", 1),
      unit: rule.fetch("unit", "weeks"),
      critical: suggestion.critical?,
      instructions: suggestion.instructions,
      reminder_time: ReminderTime.to_field(suggestion.reminder_minute),
      suggestion_key: suggestion.key
    )
  end

  def self.first_day(recurrence)
    case recurrence
    when Recurrence::Once then recurrence.due_on
    when Recurrence::Fixed then recurrence.anchor_on
    when Recurrence::Sliding then recurrence.start_on
    end
  end

  def sliding?
    recurrence_type == "sliding"
  end

  def fixed?
    recurrence_type == "fixed"
  end

  def on_demand?
    recurrence_type == "on_demand"
  end

  def repeating?
    sliding? || fixed?
  end

  # The rule as typed so far, for the preview of the next dates (nil while incomplete or invalid). Editing a task
  # whose open date is kept (Tasks::Update), fixed dates keep the rule of the task: its anchor and its day.
  def preview_rule(task: nil)
    return nil if on_demand? || due_on.nil? || !recurrence_type.in?(KINDS)
    return task.recurrence if fixed? && date_kept?(task)

    typed_rule
  end

  # The next dates of the rule as typed (UX review v3: "on vérifie sans comprendre le moteur"), each one assumed done on
  # its day: the first one as saved (Task#first_due_at!, never past the tolerance), or the open date kept when editing.
  def upcoming_dates(today: Time.zone.today, count: 3, task: nil)
    rule = preview_rule(task:)
    return [] unless rule

    first = date_kept?(task) ? task.pending_occurrence.due_at.to_date : first_date(rule, today)
    case rule
    when Recurrence::Once then [ first ]
    when Recurrence::Sliding
      following(first, count) { |last| rule.next_due_at(last_completed_at: last.in_time_zone) }
    else following(first, count) { |last| rule.next_due_at(last_completed_at: nil, last_due_on: last) }
    end
  end

  # Whether editing the task leaves its open date as it is (Tasks::Update): the same date, type and, on fixed dates,
  # the same step and days.
  def date_kept?(task)
    pending = task&.pending_occurrence
    pending.present? && pending.due_at.to_date == due_on && same_rule_as?(task)
  end

  # The same type and, on fixed dates, the same step and days (every other week turned into every month on the same
  # date is a new rule, which starts from that date).
  def same_rule_as?(task)
    return false unless task.recurrence_type == recurrence_type
    return true unless task.fixed?

    before = task.recurrence
    after = Recurrence.build(type: "fixed", config: recurrence_config.merge(task.recurrence_config.slice("anchor_on")))
    [ before.interval, before.unit, before.weekdays ] == [ after.interval, after.unit, after.weekdays ]
  rescue Recurrence::InvalidConfig
    false
  end

  # The checked days, as ISO numbers ("1" from a check box, or 1); blanks dropped (the hidden field of check boxes),
  # nil for what is not a number (refused by the validation).
  def weekday_numbers
    Array(weekdays).compact_blank.map { |day| Integer(day.to_s, exception: false) }.uniq.sort_by(&:to_i)
  end

  def task_attributes
    {
      title: title.strip,
      recurrence_type:,
      recurrence_config:,
      importance: critical && !on_demand? ? "critical" : "flexible", # nothing to miss when done when needed
      instructions: instructions.to_s.strip.presence,
      reminder_minute: (ReminderTime.from_field(reminder_time) unless on_demand?),
      suggestion_key: (suggestion_key if Catalogue.suggestion(suggestion_key))
    }
  end

  private

  def recurrence_config
    if sliding?
      { "interval" => interval, "unit" => unit, "start_on" => due_on.iso8601 }
    elsif fixed?
      config = { "anchor_on" => due_on.iso8601, "interval" => interval, "unit" => unit }
      days = weekday_numbers
      days.any? && unit == "weeks" ? config.merge("weekdays" => days) : config
    elsif on_demand?
      {}
    else
      { "due_on" => due_on.iso8601 }
    end
  end

  # Every N days (1 to 60), weeks (1 to 52), months (1 to 24) or years (1 to 10) after the last time; fixed dates in
  # weeks, months (1 to 12) or years.
  def interval_must_fit_unit
    range = UNITS.fetch(recurrence_type)[unit]
    return if range && interval.is_a?(Integer) && range.cover?(interval)

    errors.add(:interval, fixed? ? :fixed_range : :sliding_range)
  end

  def typed_rule
    Recurrence.build(type: recurrence_type, config: recurrence_config)
  rescue Recurrence::InvalidConfig
    nil
  end

  # The first date as Task#first_due_at! gives it: never past the tolerance (fixed dates: the first date of the rule
  # from there).
  def first_date(rule, today)
    grace_days = Tolerance.grace_days(importance: critical ? "critical" : "flexible", recurrence: rule)
    return rule.next_due_at(last_completed_at: nil, not_before: today - grace_days.to_i).to_date if fixed?

    Tolerance.earliest(due_on.in_time_zone, grace_days:, today:).to_date
  end

  def following(first, count)
    (count - 1).times.each_with_object([ first ]) { |_, dates| dates << yield(dates.last).to_date }
  end

  def weekdays_must_be_days
    errors.add(:weekdays, :invalid) unless weekday_numbers.all? { |day| Recurrence::Fixed::WEEKDAYS.cover?(day) }
  end
end
