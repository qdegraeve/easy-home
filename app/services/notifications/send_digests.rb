module Notifications
  # Sends the morning digests whose time has come today: users who enabled them, with at least one phone, and no
  # digest sent yet today. Run every few minutes by SendDigestsJob, so a digest leaves within minutes of its time.
  # Up to LATENESS after it (a deploy, a queue outage), not later: a morning digest never arrives in the evening.
  # The time and the day are those of the user's time zone (User#time_zone, ADR 0033).
  class SendDigests
    include Dry::Monads[:result]

    LATENESS = 2 * 60 # minutes

    def call(now: Time.current)
      users = User.where(digest_enabled: true).where(id: Session.joins(:push_devices).select(:user_id))
      sent = users.find_each.count do |user|
        Time.use_zone(user.time_zone) { send_if_due(user, now.in_time_zone) }
      end

      Success(sent)
    end

    private

    def send_if_due(user, now)
      today = now.to_date
      minute = (now.hour * 60) + now.min
      return false unless ((minute - LATENESS)..minute).cover?(user.digest_minute)
      return false if user.last_digest_on && user.last_digest_on >= today

      SendDigest.new.call(user:, today:).success?
    end
  end
end
