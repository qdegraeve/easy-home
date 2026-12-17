class TaskOccurrence < ApplicationRecord
  belongs_to :task
  belongs_to :completed_by, class_name: "User", optional: true

  # missed: past its tolerance without being done (Tasks::MarkMissed); postponed: moved to the next day
  # (Tasks::Postpone). completed_at is then when it was closed.
  enum :status, { pending: "pending", done: "done", missed: "missed", postponed: "postponed" }, validate: true
  # Who closed it: a person (completed_by, nil for an old record), from the app or from the "Fait" button of its
  # notification (ADR 0021), or the rain (Plants::RecordRain, ADR 0015).
  enum :source, { manual: "manual", notification: "notification", rain: "rain" }, prefix: :by, validate: true

  # The token of the "Fait" button of a reminder (ADR 0021): this user does this occurrence, for 2 days, nothing else.
  COMPLETION_TOKEN_LIFETIME = 2.days

  validates :due_at, presence: true
  validates :completed_at, presence: true, unless: :pending?

  def completion_token(user_id:)
    self.class.completion_tokens.generate([ id, user_id ], expires_in: COMPLETION_TOKEN_LIFETIME, purpose: :complete)
  end

  # [occurrence, user] of a valid token, nil when invalid, expired, or either one is gone.
  def self.from_completion_token(token)
    occurrence_id, user_id = completion_tokens.verified(token.to_s, purpose: :complete)
    return unless occurrence_id && user_id

    occurrence = find_by(id: occurrence_id)
    user = User.find_by(id: user_id)
    [ occurrence, user ] if occurrence && user
  end

  def self.completion_tokens
    Rails.application.message_verifier(:push_completion)
  end

  # Due today or late: "Fait" is the main action and "Reporter" is offered.
  def due_by?(date = Time.zone.today)
    due_at.to_date <= date
  end

  # "Fait" can be offered on this open occurrence: any day, except for a task done on its day (Task#done_on_its_day?),
  # from the day before its date only (the bins, taken out the evening before).
  def completable?(today = Time.zone.today)
    pending? && (due_by?(today.next_day) || !task.done_on_its_day?)
  end

  # The days it can be noted done on ("Fait hier", "Un autre jour", Tasks::Complete checks them again): up to today,
  # within a year, after the last completion and the last postponement; from the evening before its date for a task
  # done on its day; before the next date for a caught up miss. Empty when only today is possible, or not even today.
  def done_on_days(today = Time.zone.today)
    first = [
      today - Tasks::Complete::MAX_DAYS_AGO,
      last_closed_at["done"]&.in_time_zone&.to_date&.next_day,
      last_closed_at["postponed"]&.in_time_zone&.to_date&.next_day,
      (due_at.to_date.prev_day if task.done_on_its_day?)
    ].compact.max
    next_due_at = task.pending_occurrence&.due_at if missed?
    first..(next_due_at ? [ today, next_due_at.to_date.prev_day ].min : today)
  end

  # When its task was last done and last postponed ({ "done" => time, "postponed" => time }), for #done_on_days; set
  # for a whole list at once by .preload_last_closed_at, else read here.
  attr_writer :last_closed_at

  def last_closed_at
    @last_closed_at ||= task.occurrences.where(status: [ :done, :postponed ]).group(:status).maximum(:completed_at)
  end

  def last_closed_at_loaded?
    !@last_closed_at.nil?
  end

  # One query for the "Fait" menus of a list (DoneMenuComponent), rather than one per row.
  def self.preload_last_closed_at(occurrences)
    return if occurrences.empty?

    maxima = where(task_id: occurrences.map(&:task_id), status: [ :done, :postponed ])
      .group(:task_id, :status).maximum(:completed_at)
    occurrences.each do |occurrence|
      occurrence.last_closed_at = [ "done", "postponed" ].index_with { |status| maxima[[ occurrence.task_id, status ]] }
    end
  end

  # The days offered for several occurrences done at once (the waterings of a line): those of any of them, each one
  # then done if its own days allow it (Tasks::CompleteMany).
  def self.done_on_days_of(occurrences, today = Time.zone.today)
    preload_last_closed_at(occurrences.reject(&:last_closed_at_loaded?))
    occurrences.map { |occurrence| occurrence.done_on_days(today).begin }.min..today
  end

  def self.done_on?(date)
    done.where(completed_at: date.in_time_zone.all_day).exists?
  end
end
