require "rails_helper"

RSpec.describe Notifications::DismissReminder do
  include ActiveJob::TestHelper

  let(:household) { create(:household) }
  let(:user) { create(:household_member, household:, role: :member).user }
  let!(:device) { create(:push_device, owner: create(:session, user:)) }
  let(:task) { create(:task, household:, subject: nil, template_key: nil, title: "Sortir la poubelle jaune") }

  it "removes the notification of the task from the phones that received its reminder (ADR 0021)" do
    occurrence = task.occurrences.create!(due_on: Time.zone.today, reminders_sent: 2)

    expect { described_class.new.call(occurrence:) }
      .to have_enqueued_job(ApplicationPushNotificationJob)
      .exactly(1).times.with(anything, push(kind: :dismiss, thread: "task-#{task.id}"), device)
  end

  it "sends nothing for an occurrence never reminded" do
    occurrence = task.occurrences.create!(due_on: Time.zone.today)

    expect { described_class.new.call(occurrence:) }.not_to have_enqueued_job(ApplicationPushNotificationJob)
  end

  it "is sent whenever the task is done, from the app as well" do
    occurrence = task.occurrences.create!(due_on: Time.zone.today, reminders_sent: 1)

    expect { Tasks::Complete.new.call(occurrence:, user:) }
      .to have_enqueued_job(ApplicationPushNotificationJob).with(anything, push(kind: :dismiss), device)
  end
end
