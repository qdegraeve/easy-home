# The content of a data-only push notification (ApplicationPushNotification.data_only, ADR 0021), as enqueued for
# ApplicationPushNotificationJob: push(title: "…", kind: "reminder").
module PushNotificationMatchers
  def push(**data)
    hash_including(data: hash_including(**data.transform_values { |value| value.is_a?(Symbol) ? value.to_s : value }))
  end
end

RSpec.configure do |config|
  config.include PushNotificationMatchers
end
