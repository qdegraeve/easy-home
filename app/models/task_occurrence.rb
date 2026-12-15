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

  def self.done_on?(date)
    done.where(completed_at: date.in_time_zone.all_day).exists?
  end
end
