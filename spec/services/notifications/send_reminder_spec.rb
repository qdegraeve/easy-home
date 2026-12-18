require "rails_helper"

RSpec.describe Notifications::SendReminder do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }
  let(:user) { create(:household_member, household:, role: :member).user }
  let!(:device) { create(:push_device, owner: create(:session, user:)) }
  let(:bins) do
    task = create(:task, household:, subject: nil, template_key: nil, title: "Sortir la poubelle jaune",
                         importance: :critical, reminder_minute: 19 * 60)
    task.occurrences.create!(due_at: Time.zone.parse("2026-12-01 00:00"))
  end

  around { |example| travel_to(Time.zone.parse("2026-12-01 19:00")) { example.run } }

  it "sends the task to each phone of the members who follow the household, opening its sheet" do
    other_phone = create(:push_device, owner: create(:session, user:))

    expect { described_class.new.call(occurrence: bins) }
      .to have_enqueued_job(ApplicationPushNotificationJob).with(
        "ApplicationPushNotification",
        push(kind: :reminder, title: "Sortir la poubelle jaune", path: "/tasks/#{bins.task_id}",
             thread: "task-#{bins.task_id}"),
        device
      ).and have_enqueued_job(ApplicationPushNotificationJob).with(anything, anything, other_phone)
    expect(bins.reload).to have_attributes(reminders_sent: 1, last_reminded_at: Time.current)
  end

  it "gives each account its own notification, whose Fait button does this occurrence as this account (ADR 0021)" do
    other = create(:household_member, household:, role: :member).user
    other_phone = create(:push_device, owner: create(:session, user: other))

    described_class.new.call(occurrence: bins)

    tokens = enqueued_jobs.to_h do |job|
      _class_name, notification, phone = ActiveJob::Arguments.deserialize(job[:args])
      [ phone, notification[:data][:token] ]
    end
    expect(TaskOccurrence.from_completion_token(tokens[device])).to eq([ bins, user ])
    expect(TaskOccurrence.from_completion_token(tokens[other_phone])).to eq([ bins, other ])
  end

  it "says a follow-up, and names the plant or equipment of the task, never its instructions" do
    plant = create(:plant, household:, name: "Citronnier")
    task = create(:task, household:, subject: plant, template_key: nil, title: "Tailler", reminder_minute: 18 * 60,
                         importance: :critical, instructions: "Couper les gourmands.")
    occurrence = task.occurrences.create!(due_at: Time.zone.parse("2026-12-01 00:00"), reminders_sent: 1,
                                          last_reminded_at: 1.hour.ago)

    expect { described_class.new.call(occurrence:) }
      .to have_enqueued_job(ApplicationPushNotificationJob)
      .with(anything, push(title: "Toujours à faire : tailler · Citronnier"), device)
    expect(enqueued_jobs.to_s).not_to include("Couper les gourmands")
  end

  describe "for an account following several households" do
    let(:household) { create(:household, name: "La Case") }
    let(:paul) { create(:household, name: "Chez Paul") }

    it "leaves the title unchanged for an account following one household" do
      expect { described_class.new.call(occurrence: bins) }
        .to have_enqueued_job(ApplicationPushNotificationJob)
        .with(anything, push(title: "Sortir la poubelle jaune"), device)
    end

    it "leads the title with the household" do
      create(:household_member, household: paul, user:, role: :member)

      expect { described_class.new.call(occurrence: bins) }
        .to have_enqueued_job(ApplicationPushNotificationJob)
        .with(anything, push(title: "La Case · Sortir la poubelle jaune"), device)
    end

    it "leads the title of a follow-up with the household too" do
      create(:household_member, household: paul, user:, role: :member)
      bins.update!(reminders_sent: 1, last_reminded_at: Time.zone.parse("2026-12-01 19:00"))
      travel_to(Time.zone.parse("2026-12-01 20:00"))

      expect { described_class.new.call(occurrence: bins) }
        .to have_enqueued_job(ApplicationPushNotificationJob)
        .with(anything, push(title: "La Case · Toujours à faire : sortir la poubelle jaune"), device)
    end

    it "truncates a long household name" do
      household.update!(name: "La maison de famille au bord de la mer")
      create(:household_member, household: paul, user:, role: :member)

      expect { described_class.new.call(occurrence: bins) }
        .to have_enqueued_job(ApplicationPushNotificationJob)
        .with(anything, push(title: "La maison de famille au… · Sortir la poubelle jaune"), device)
    end

    it "does not count a guest household outside their period or with nothing opened, nor an unfollowed one" do
      create(
        :household_member,
        household: paul,
        user:,
        role: :guest,
        guest_full_access: true,
        access_ends_on: Date.new(2026, 11, 30)
      )
      create(:household_member, household: create(:household), user:, role: :guest)
      create(:household_member, household: create(:household), user:, role: :member, digest: false)

      expect { described_class.new.call(occurrence: bins) }
        .to have_enqueued_job(ApplicationPushNotificationJob)
        .with(anything, push(title: "Sortir la poubelle jaune"), device)
    end

    it "counts a guest household during their period, with tasks opened" do
      create(:household_member, household: paul, user:, role: :guest, guest_full_access: true)

      expect { described_class.new.call(occurrence: bins) }
        .to have_enqueued_job(ApplicationPushNotificationJob)
        .with(anything, push(title: "La Case · Sortir la poubelle jaune"), device)
    end

    it "counts per recipient: two accounts of the same reminder get different titles" do
      create(:household_member, household: paul, user:, role: :member)
      other = create(:household_member, household:, role: :member).user
      other_phone = create(:push_device, owner: create(:session, user: other))

      described_class.new.call(occurrence: bins)

      titles = enqueued_jobs.to_h do |job|
        _class_name, notification, phone = ActiveJob::Arguments.deserialize(job[:args])
        [ phone, notification[:data][:title] ]
      end
      expect(titles).to eq(
        device => "La Case · Sortir la poubelle jaune",
        other_phone => "Sortir la poubelle jaune"
      )
    end
  end

  it "reaches a member whose digest is off, not a guest with nothing opened, an unfollowing member, another home" do
    user.update!(digest_enabled: false)
    guest = create(:household_member, household:, role: :guest).user
    create(:push_device, owner: create(:session, user: guest))
    unfollowing = create(:household_member, household:, role: :member, digest: false).user
    create(:push_device, owner: create(:session, user: unfollowing))
    create(:push_device, owner: create(:session, user: create(:user, :with_household)))

    expect { described_class.new.call(occurrence: bins) }
      .to have_enqueued_job(ApplicationPushNotificationJob).exactly(1).times.with(anything, anything, device)
  end

  it "reaches a guest to whom the task is opened, during their period only (ADR 0019)" do
    guest = create(:household_member, household:, role: :guest)
    guest_phone = create(:push_device, owner: create(:session, user: guest.user))
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Household:#{household.id}" ],
                                                              ends_on: "2026-12-01" })

    expect { described_class.new.call(occurrence: bins) }
      .to have_enqueued_job(ApplicationPushNotificationJob).with(anything, anything, guest_phone)

    guest.update!(access_ends_on: Date.new(2026, 11, 30))
    expect(described_class.recipients(bins.task)).to eq([ device ])
  end

  it "never reaches a read-only guest, even with the task opened (ADR 0024)" do
    guest = create(:household_member, household:, role: :guest)
    create(:push_device, owner: create(:session, user: guest.user))
    Members::SetGuestAccess.new.call(member: guest, params: { full_access: "1", read_only: "1" })

    expect(described_class.recipients(bins.task)).to eq([ device ])
  end

  it "claims each send once: a second run with the same count, or a closed occurrence, sends nothing" do
    stale = TaskOccurrence.find(bins.id)
    described_class.new.call(occurrence: bins)

    expect { expect(described_class.new.call(occurrence: stale).failure.first).to eq(:already_sent) }
      .not_to have_enqueued_job(ApplicationPushNotificationJob)

    done = bins.reload.tap { _1.update!(status: :done, completed_at: Time.current) }
    expect(described_class.new.call(occurrence: done).failure.first).to eq(:already_sent)
  end

  describe "through the day" do
    def run(at)
      travel_to(Time.zone.parse("2026-12-01 #{at}"))
      Notifications::SendReminders.new.call.value!
    end

    it "stops the follow-ups once postponed, and reminds the next day at the same time" do
      bins
      expect(run("19:00")).to eq(1)
      travel_to(Time.zone.parse("2026-12-01 19:30"))
      Tasks::Postpone.new.call(occurrence: bins, user:)
      expect(run("20:00")).to eq(0)

      travel_to(Time.zone.parse("2026-12-02 18:59"))
      expect(Notifications::SendReminders.new.call.value!).to eq(0)
      travel_to(Time.zone.parse("2026-12-02 19:00"))
      expect(Notifications::SendReminders.new.call.value!).to eq(1)
    end

    it "sends a new reminder time as a new reminder, even when the former one was sent today" do
      bins.task.update!(importance: :flexible, reminder_minute: 8 * 60)
      expect(run("08:00")).to eq(1)

      travel_to(Time.zone.parse("2026-12-01 09:00"))
      task = bins.task
      Tasks::Update.new.call(task:, params: TaskForm.from(task).attributes.merge("reminder_time" => "19:00"))

      expect(run("18:55")).to eq(0)
      expect(run("19:00")).to eq(1)
    end

    it "stops the follow-ups of a task that became flexible after its first reminder" do
      bins
      expect(run("19:00")).to eq(1)
      bins.task.update!(importance: :flexible)

      expect(run("20:00")).to eq(0)
    end
  end
end
