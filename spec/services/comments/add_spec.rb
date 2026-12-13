require "rails_helper"

RSpec.describe Comments::Add do
  let(:household) { create(:household) }
  let(:author) { create(:user) }
  let(:plant) { create(:plant, household:) }
  let(:picture) { Rack::Test::UploadedFile.new(file_fixture("plant.png"), "image/png") }

  def add(on, **params)
    described_class.new.call(author:, on:, params:)
  end

  it "adds a text comment on a plant, by its author" do
    comment = add(plant, body: "  Les feuilles jaunissent.  ").value!

    expect(comment).to have_attributes(subject: plant, household:, author:, task: nil, photo: nil,
                                       body: "Les feuilles jaunissent.")
  end

  it "adds the attached photo to the photos of the subject" do
    equipment = create(:equipment, household:)

    comment = add(equipment, body: "Le joint fuit.", photo: picture).value!

    expect(comment.photo).to be_present
    expect(equipment.photos).to eq([ comment.photo ])
  end

  it "puts a comment written from a task of a plant on the plant, naming the task, its photo with the plant's" do
    pruning = create(:task, household:, subject: plant, template_key: nil, title: "Tailler")

    comment = add(pruning, body: "Vu des cochenilles.", photo: picture).value!

    expect(comment).to have_attributes(subject: plant, task: pruning)
    expect(plant.photos).to eq([ comment.photo ])
    expect(pruning.photos).to be_empty
  end

  it "keeps a comment written from a task of the house on the task" do
    bins = create(:task, household:, subject: nil, template_key: nil, title: "Poubelle jaune")

    comment = add(bins, body: "Bac cassé, à signaler.", photo: picture).value!

    expect(comment).to have_attributes(subject: bins, task: bins)
    expect(bins.subject_photos).to eq([ comment.photo ])
    expect(bins.photos).to be_empty # a remark, not how to do the task
  end

  it "refuses an empty text, and keeps nothing" do
    result = add(plant, body: " ", photo: picture)

    expect(result.failure.first).to eq(:invalid)
    expect(result.failure.last.errors).to include(:body)
    expect(Comment.count).to eq(0)
    expect(Photo.count).to eq(0)
  end

  it "keeps neither the comment nor the photo when the photo cannot be read" do
    result = add(plant, body: "Et là ?", photo: truncated_jpeg)

    expect(result.failure.first).to eq(:invalid)
    expect(result.failure.last.errors).to include(:photo)
    expect(Comment.count).to eq(0)
    expect(Photo.count).to eq(0)
  end

  it "refuses a file that is not a picture" do
    result = add(plant, body: "Et là ?", photo: Rack::Test::UploadedFile.new(file_fixture("not_an_image.jpg")))

    expect(result.failure.last.errors).to include(:photo)
  end

  it "refuses a comment on an archived plant, also from one of its tasks" do
    pruning = create(:task, household:, subject: plant, template_key: nil)
    plant.update!(archived_at: Time.current)

    expect(add(plant, body: "Encore là ?").failure.first).to eq(:subject_archived)
    expect(add(pruning, body: "Encore là ?").failure.first).to eq(:subject_archived)
  end
end
