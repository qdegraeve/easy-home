require "rails_helper"
require Rails.root.join("db/migrate/20261213100000_add_task_to_photos")

# Data transformation (docs/tests.md): the photos of a task of an element move to the element and name the task; those
# of a task of the house name it, except the photos of its comments; the other photos stay as they are.
RSpec.describe AddTaskToPhotos do
  let(:migration) { described_class.new.tap { _1.verbose = false } }
  let(:connection) { ActiveRecord::Base.connection }

  def columns_of(photo)
    connection.select_one("SELECT subject_type, subject_id, task_id FROM photos WHERE id = #{photo.id}")
  end

  after { migration.up unless connection.column_exists?(:photos, :task_id) }

  it "moves the photos of a task of an element to the element, and names the tasks" do
    plant = create(:plant)
    pruning = create(:task, household: plant.household, subject: plant, template_key: nil)
    bins = create(:task, household: plant.household, subject: nil, template_key: nil)
    of_pruning = create(:photo, plant:, task: pruning)
    of_bins = create(:photo, plant: nil, subject: bins, task: bins)
    of_bins_comment = create(:photo, plant: nil, subject: bins)
    create(:comment, subject: bins, task: bins, photo: of_bins_comment)
    of_plant = create(:photo, plant:)
    orphan = create(:photo, plant:)
    migration.down # the photos of a task as they were: the task is their subject
    connection.execute("UPDATE photos SET subject_type = 'Task', subject_id = 0 WHERE id = #{orphan.id}")

    migration.up

    expect(columns_of(of_pruning)).to eq("subject_type" => "Plant", "subject_id" => plant.id, "task_id" => pruning.id)
    expect(columns_of(of_bins)).to eq("subject_type" => "Task", "subject_id" => bins.id, "task_id" => bins.id)
    expect(columns_of(of_bins_comment)).to eq("subject_type" => "Task", "subject_id" => bins.id, "task_id" => nil)
    expect(columns_of(of_plant)).to eq("subject_type" => "Plant", "subject_id" => plant.id, "task_id" => nil)
    expect(columns_of(orphan)).to include("task_id" => nil) # its task is gone: it names none
  end

  it "gives the photos back to their task on the way down" do
    plant = create(:plant)
    pruning = create(:task, household: plant.household, subject: plant, template_key: nil)
    photo = create(:photo, plant:, task: pruning)

    migration.down

    expect(connection.select_one("SELECT subject_type, subject_id FROM photos WHERE id = #{photo.id}"))
      .to eq("subject_type" => "Task", "subject_id" => pruning.id)
  end
end
