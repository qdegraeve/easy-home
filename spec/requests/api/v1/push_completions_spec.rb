require "rails_helper"

# The "Fait" button of a reminder (ADR 0021): the app calls it in the background, without session nor cookie.
RSpec.describe "Push completions", type: :request do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }
  let(:lea) { create(:user, name: "Léa") }
  let(:member) { create(:household_member, household:, role: :member, user: lea) }
  let(:task) do
    create(:task, household:, subject: nil, template_key: nil, title: "Sortir la poubelle jaune",
                  reminder_minute: 19 * 60)
  end
  let(:occurrence) { task.occurrences.create!(due_at: Time.zone.parse("2026-12-01 00:00"), reminders_sent: 1) }

  around { |example| travel_to(Time.zone.parse("2026-12-01 19:05")) { example.run } }

  def complete(token)
    post api_v1_push_completions_path, params: { token: }, as: :json
  end

  it "does the task as the account of the notification, and removes it from the other phones" do
    other_phone = create(:push_device, owner: create(:session, user: create(:household_member, household:).user))

    expect { complete(occurrence.completion_token(user_id: member.user_id)) }
      .to have_enqueued_job(ApplicationPushNotificationJob)
      .with(anything, push(kind: :dismiss, thread: "task-#{task.id}"), other_phone)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("status" => "done")
    expect(occurrence.reload).to have_attributes(status: "done", completed_by: lea, source: "notification")
    expect(task.occurrences.pending.count).to eq(1) # the next one
    expect(response.headers["Set-Cookie"]).to be_nil
  end

  it "says who already did it, and changes nothing" do
    Tasks::Complete.new.call(occurrence:, user: lea)
    other = create(:household_member, household:, role: :member)

    complete(occurrence.completion_token(user_id: other.user_id))

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("status" => "already_done", "by" => "Léa")
    expect(task.occurrences.done.count).to eq(1)
  end

  it "refuses an account that may no longer do it: removed from the household in between" do
    token = occurrence.completion_token(user_id: member.user_id)
    member.destroy!

    complete(token)

    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body).to eq("status" => "forbidden")
    expect(occurrence.reload).to be_pending
  end

  it "refuses a disabled account (ADR 0025)" do
    token = occurrence.completion_token(user_id: member.user_id)
    lea.update!(disabled_at: Time.current)

    complete(token)

    expect(response).to have_http_status(:forbidden)
    expect(occurrence.reload).to be_pending
  end

  it "refuses a guest made read only after the reminder was sent (ADR 0024)" do
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(member: guest, params: { full_access: "1" })
    token = occurrence.completion_token(user_id: guest.user_id)
    guest.update!(guest_read_only: true)

    complete(token)

    expect(response).to have_http_status(:forbidden)
    expect(occurrence.reload).to be_pending
  end

  it "refuses an expired, altered or missing token" do
    token = occurrence.completion_token(user_id: member.user_id)

    travel(TaskOccurrence::COMPLETION_TOKEN_LIFETIME + 1.second)
    complete(token)
    expect(response).to have_http_status(:gone)
    expect(response.parsed_body).to eq("status" => "expired")

    complete("#{token}x")
    expect(response).to have_http_status(:gone)
    complete(nil)
    expect(response).to have_http_status(:gone)
    expect(occurrence.reload).to be_pending
  end

  it "refuses a token of another purpose, even signed by the app" do
    other_purpose = TaskOccurrence.completion_tokens.generate([ occurrence.id, member.user_id ], purpose: :other)

    complete(other_purpose)

    expect(response).to have_http_status(:gone)
  end

  it "says when the task is no longer to do at all" do
    token = occurrence.completion_token(user_id: member.user_id)
    task.update!(active: false)

    complete(token)

    expect(response).to have_http_status(:conflict)
    expect(response.parsed_body).to eq("status" => "closed")
  end
end
