require "rails_helper"

RSpec.describe ApplicationPushNotification do
  def firebase_payload(notification)
    notification.token = "phone-token"
    ActionPushNative::Service::Fcm.new({}).send(:payload_from, notification)
  end

  it "sends data only, so that the app builds the notification with its Fait button (ADR 0021)" do
    notification = described_class.data_only(kind: :reminder, title: "Sortir la poubelle jaune", path: "/tasks/1",
                                             thread: "task-1", token: "signed")

    expect(firebase_payload(notification)).to eq(
      message: {
        token: "phone-token",
        data: { kind: "reminder", title: "Sortir la poubelle jaune", path: "/tasks/1",
                thread: "task-1", token: "signed" },
        android: { collapse_key: "task-1", priority: "high" }
      }
    )
  end

  it "sends a dismiss with a normal priority, as it shows nothing" do
    payload = firebase_payload(described_class.data_only(kind: :dismiss, thread: "task-1"))

    expect(payload[:message][:data]).to eq(kind: "dismiss", thread: "task-1")
    expect(payload[:message][:android]).to eq(collapse_key: "task-1", priority: "normal")
  end

  it "refuses a kind the app does not know" do
    expect { described_class.data_only(kind: :unknown) }.to raise_error(ArgumentError)
  end
end
