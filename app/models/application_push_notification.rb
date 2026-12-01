# Push notifications sent through Firebase Cloud Messaging (action_push_native, ADR 0012). Disabled in tests by the
# gem: specs check the enqueued delivery jobs.
class ApplicationPushNotification < ActionPushNative::Notification
  KINDS = %w[reminder digest test dismiss].freeze

  # Data only (ADR 0021): the app builds the notification itself, with its "Fait" button, whether it is open or not.
  # thread: the notification it replaces on the phone (a follow-up, a dismiss). A dismiss shows nothing: normal
  # priority, as Android holds back the high priority messages that show nothing.
  def self.data_only(kind:, title: nil, body: nil, path: nil, thread: nil, token: nil)
    raise ArgumentError, "unknown kind: #{kind}" unless KINDS.include?(kind.to_s)

    data = { kind: kind.to_s, title:, body:, path:, thread:, token: }.compact
    with_data(data).new(thread_id: thread, high_priority: kind.to_s != "dismiss")
  end
end
