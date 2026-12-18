require "rails_helper"

RSpec.describe Task, type: :model do
  include ActiveJob::TestHelper

  it "deletes the photos of a task of the house with it, files included: those of its sheet and of its comments" do
    bins = create(:task, subject: nil, template_key: nil)
    of_sheet = create(:photo, plant: nil, subject: bins, task: bins)
    of_comment = create(:photo, plant: nil, subject: bins)
    blob_ids = [ of_sheet, of_comment ].map { _1.image.blob.id }

    expect(bins.photos).to eq([ of_sheet ])
    perform_enqueued_jobs { bins.destroy! }

    expect(Photo.where(id: [ of_sheet.id, of_comment.id ])).to be_empty
    expect(ActiveStorage::Blob.where(id: blob_ids)).to be_empty
  end

  it "names the photos taken from it, and leaves them to its element once deleted" do
    plant = create(:plant)
    pruning = create(:task, household: plant.household, subject: plant, template_key: nil)
    older = create(:photo, plant:, task: pruning, taken_at: 2.days.ago)
    newer = create(:photo, plant:, task: pruning, taken_at: 1.day.ago)
    create(:photo, plant:)

    expect(pruning.photos).to eq([ newer, older ])

    pruning.destroy!

    expect(plant.photos.where(id: [ older.id, newer.id ]).count).to eq(2)
    expect(older.reload.task).to be_nil
  end

  it "takes no new photo once stopped" do
    expect(build(:task, active: false)).to be_archived
    expect(build(:task)).not_to be_archived
  end

  it { is_expected.to validate_presence_of(:title) }

  it "rejects a subject of another household" do
    task = build(:task, subject: create(:plant))

    expect(task).not_to be_valid
    expect(task.errors[:subject]).to be_present
  end

  it "keeps a subject whole or none (enforced by the database)" do
    task = create(:task, subject: nil, template_key: nil)

    expect { task.update_columns(subject_type: "Plant") }
      .to raise_error(ActiveRecord::StatementInvalid, /subject_whole/)
  end

  it "lists as to do only the active tasks with an open occurrence" do
    open_task = create(:task, subject: nil, template_key: nil)
    open_task.occurrences.create!(due_on: Time.zone.today)
    create(:task, subject: nil, template_key: nil) # done one-off: no open occurrence
    stopped = create(:task, subject: nil, template_key: nil, active: false)
    stopped.occurrences.create!(due_on: Time.zone.today)

    expect(described_class.to_do).to eq([ open_task ])
  end

  it "accepts a task without a subject" do
    expect(build(:task, subject: nil)).to be_valid
  end

  it "rejects an invalid recurrence" do
    expect(build(:task, interval_days: 0)).not_to be_valid
    expect(build(:task, recurrence_config: {})).not_to be_valid
  end

  it "never changes household" do
    task = create(:task)

    expect { task.update(household: create(:household)) }.to raise_error(ActiveRecord::ReadonlyAttributeError)
  end

  it "accepts only one open occurrence at a time (enforced by the database)" do
    task = create(:task)
    create(:task_occurrence, task:)

    expect { create(:task_occurrence, task:) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "has no reminder when done when needed" do
    task = build(:task, recurrence_type: :on_demand, recurrence_config: {}, reminder_minute: 19 * 60)

    expect(task).not_to be_valid
  end

  it "gives the last completion of each task, done ones only" do
    salt, rinse, never = Array.new(3) { create(:task, recurrence_type: :on_demand, recurrence_config: {}) }
    salt.occurrences.create!(status: :done, due_on: 2.days.ago.to_date, completed_at: 2.days.ago)
    last = salt.occurrences.create!(status: :done, due_on: 1.days.ago.to_date, completed_at: 1.day.ago)
    rinse.occurrences.create!(status: :missed, due_on: 1.days.ago.to_date, completed_at: 1.day.ago)

    expect(described_class.last_done_at_by_id([ salt, rinse, never ])).to eq(salt.id => last.completed_at)
  end
end
