module Notifications
  # Removes the notification of a task done from the phones it was sent to (ADR 0021): two members do not take out the
  # same bin. Only when a reminder was sent for this occurrence; the phones are those it would reach now
  # (SendReminder.recipients), which received it unless the household changed in between.
  class DismissReminder
    include Dry::Monads[:result]

    def call(occurrence:)
      return Success(0) unless occurrence.reminders_sent.positive?

      task = occurrence.task
      devices = SendReminder.recipients(task)
      if devices.any?
        ApplicationPushNotification.data_only(kind: :dismiss, thread: SendReminder.thread(task))
          .deliver_later_to(devices)
      end
      Success(devices.size)
    end
  end
end
