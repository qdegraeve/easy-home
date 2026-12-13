require "rails_helper"

RSpec.describe Photo, type: :model do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  it "accepts a corrected day, at the start of that local day" do
    photo = build(:photo, taken_at: "2026-11-05")

    expect(photo).to be_valid
    expect(photo.taken_at).to eq(Time.zone.parse("2026-11-05 00:00"))
  end

  it "accepts today and rejects the future" do
    expect(build(:photo, taken_at: "2026-11-16")).to be_valid

    photo = build(:photo, taken_at: "2026-11-17")
    expect(photo).not_to be_valid
    expect(photo.errors.full_messages).to eq([ "Date de la photo ne peut pas être dans le futur" ])
  end

  it "requires a date" do
    expect(build(:photo, taken_at: "")).not_to be_valid
  end

  it "belongs to a subject of a known type, and says whose it is" do
    photo = create(:photo)

    expect(photo.of?(photo.subject)).to be(true)
    expect(photo.of?(create(:plant))).to be(false)
    expect(photo.of?(Household.new(id: photo.subject_id))).to be(false) # same id, another type
    photo.subject = create(:household)
    expect(photo).not_to be_valid
  end

  it "names the task it is taken from: of its element, or the task of the house it belongs to" do
    plant = create(:plant)
    pruning = create(:task, household: plant.household, subject: plant, template_key: nil)
    bins = create(:task, household: plant.household, subject: nil, template_key: nil)

    expect(build(:photo, plant:, task: pruning)).to be_valid
    expect(build(:photo, plant: nil, subject: bins, task: bins)).to be_valid
    expect(build(:photo, plant: create(:plant, household: plant.household), task: pruning)).not_to be_valid
    expect(build(:photo, plant: nil, subject: pruning, task: pruning)).not_to be_valid
    expect(build(:photo, plant: nil, subject: pruning)).not_to be_valid
    expect(build(:photo, plant:, task: bins)).not_to be_valid
  end

  it "prepares its thumbnail and large versions in the background as soon as it is saved, not on first display" do
    expect { create(:photo) }.to have_enqueued_job(ActiveStorage::TransformJob).twice
  end
end
