# A data-only notification (ApplicationPushNotification.data_only, ADR 0021) must reach Firebase without any
# android.notification block: action_push_native 0.3.1 leaves an empty one, which could make Firebase show the
# notification itself, without the app and its "Fait" button.
module FcmDataOnlyPayload
  private

  def payload_from(notification)
    super.tap do |payload|
      android = payload.dig(:message, :android)
      android.delete(:notification) if android && android[:notification].blank?
    end
  end
end

Rails.application.config.to_prepare do
  ActionPushNative::Service::Fcm.prepend(FcmDataOnlyPayload) unless ActionPushNative::Service::Fcm < FcmDataOnlyPayload
end
